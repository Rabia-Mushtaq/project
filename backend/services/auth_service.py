import hashlib
import uuid
from datetime import datetime, timedelta, timezone
from typing import Optional

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer

from backend.config import (
    ACCESS_TOKEN_EXPIRE_MINUTES,
    JWT_ALGORITHM,
    REFRESH_TOKEN_EXPIRE_DAYS,
    SECRET_KEY,
)
from backend.database import get_db_connection
from backend.models.user_schemas import TokenResponse, UserRegister, UserResponse

pwd_hasher = PasswordHasher()
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _iso(dt: datetime) -> str:
    return dt.isoformat()


def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def _row_to_user(row) -> UserResponse:
    return UserResponse(
        user_id=row["user_id"],
        email=row["email"],
        full_name=row["full_name"],
        role=row["role"],
        student_id=row["student_id"],
        is_active=bool(row["is_active"]),
        created_at=row["created_at"],
    )


def _get_user_row_by_email(email: str):
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT * FROM users WHERE lower(email)=lower(?)", (email,))
        return cur.fetchone()


def get_user_by_id(user_id: str) -> Optional[UserResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT * FROM users WHERE user_id=?", (user_id,))
        row = cur.fetchone()
        return _row_to_user(row) if row else None


def register_user(payload: UserRegister) -> UserResponse:
    email = payload.email.lower().strip()
    role = payload.role if payload.role in {"user", "researcher", "admin"} else "user"
    if len(payload.password) < 8 or not any(c.isalpha() for c in payload.password) or not any(c.isdigit() for c in payload.password):
        raise HTTPException(status_code=400, detail="Password must be at least 8 characters and include a letter and number.")
    if _get_user_row_by_email(email):
        raise HTTPException(status_code=400, detail="Email already registered.")
    now = _iso(_utcnow())
    user_id = f"user_{uuid.uuid4().hex[:12]}"
    password_hash = pwd_hasher.hash(payload.password)
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            INSERT INTO users (user_id, email, full_name, password_hash, role, student_id, is_active, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?)
            """,
            (user_id, email, payload.full_name.strip(), password_hash, role, payload.student_id, now, now),
        )
        conn.commit()
    user = get_user_by_id(user_id)
    if not user:
        raise HTTPException(status_code=500, detail="Failed to create user.")
    return user


def _create_access_token(user_id: str, role: str) -> str:
    exp = _utcnow() + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    payload = {"sub": user_id, "role": role, "exp": exp, "type": "access"}
    return jwt.encode(payload, SECRET_KEY, algorithm=JWT_ALGORITHM)


def _create_refresh_token(user_id: str) -> str:
    token_id = f"rt_{uuid.uuid4().hex[:12]}"
    exp_dt = _utcnow() + timedelta(days=REFRESH_TOKEN_EXPIRE_DAYS)
    payload = {"sub": user_id, "jti": token_id, "exp": exp_dt, "type": "refresh"}
    token = jwt.encode(payload, SECRET_KEY, algorithm=JWT_ALGORITHM)
    now = _iso(_utcnow())
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            INSERT INTO refresh_tokens (token_id, user_id, token_hash, expires_at, revoked_at, created_at)
            VALUES (?, ?, ?, ?, NULL, ?)
            """,
            (token_id, user_id, _hash_token(token), _iso(exp_dt), now),
        )
        conn.commit()
    return token


def authenticate_user(email: str, password: str) -> TokenResponse:
    row = _get_user_row_by_email(email.lower().strip())
    if not row or not bool(row["is_active"]):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password.")
    try:
        pwd_hasher.verify(row["password_hash"], password)
    except VerifyMismatchError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password.")
    user = _row_to_user(row)
    return TokenResponse(
        access_token=_create_access_token(user.user_id, user.role),
        refresh_token=_create_refresh_token(user.user_id),
        user=user,
    )


def refresh_access_token(refresh_token: str) -> str:
    try:
        payload = jwt.decode(refresh_token, SECRET_KEY, algorithms=[JWT_ALGORITHM])
    except jwt.PyJWTError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token.")
    if payload.get("type") != "refresh":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token.")
    user_id = payload.get("sub")
    token_id = payload.get("jti")
    if not user_id or not token_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token.")
    token_hash = _hash_token(refresh_token)
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            "SELECT * FROM refresh_tokens WHERE token_id=? AND user_id=? AND token_hash=?",
            (token_id, user_id, token_hash),
        )
        row = cur.fetchone()
        if not row or row["revoked_at"] is not None:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Refresh token revoked.")
        cur.execute("SELECT role, is_active FROM users WHERE user_id=?", (user_id,))
        user_row = cur.fetchone()
        if not user_row or not bool(user_row["is_active"]):
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not active.")
    return _create_access_token(user_id, user_row["role"])


def revoke_refresh_token(refresh_token: str) -> None:
    try:
        payload = jwt.decode(refresh_token, SECRET_KEY, algorithms=[JWT_ALGORITHM])
    except jwt.PyJWTError:
        return
    token_id = payload.get("jti")
    if not token_id:
        return
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            "UPDATE refresh_tokens SET revoked_at=? WHERE token_id=? AND revoked_at IS NULL",
            (_iso(_utcnow()), token_id),
        )
        conn.commit()


def get_current_user(token: str = Depends(oauth2_scheme)) -> UserResponse:
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[JWT_ALGORITHM])
    except jwt.PyJWTError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired token.")
    if payload.get("type") != "access":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token.")
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token.")
    user = get_user_by_id(user_id)
    if not user or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found or inactive.")
    return user
