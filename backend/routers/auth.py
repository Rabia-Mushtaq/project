from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm

from backend.models.user_schemas import (
    AccessTokenResponse,
    RefreshRequest,
    TokenResponse,
    UserRegister,
    UserResponse,
)
from backend.services import auth_service

router = APIRouter(prefix="/auth", tags=["Auth"])


@router.post("/register", response_model=UserResponse, status_code=status.HTTP_201_CREATED)
def register(payload: UserRegister):
    return auth_service.register_user(payload)


@router.post("/login", response_model=TokenResponse)
def login(form_data: OAuth2PasswordRequestForm = Depends()):
    return auth_service.authenticate_user(form_data.username, form_data.password)


@router.post("/refresh", response_model=AccessTokenResponse)
def refresh(payload: RefreshRequest):
    access_token = auth_service.refresh_access_token(payload.refresh_token)
    return AccessTokenResponse(access_token=access_token)


@router.get("/me", response_model=UserResponse)
def me(current_user: UserResponse = Depends(auth_service.get_current_user)):
    return current_user


@router.post("/logout")
def logout(payload: RefreshRequest):
    auth_service.revoke_refresh_token(payload.refresh_token)
    return {"message": "Logged out"}
