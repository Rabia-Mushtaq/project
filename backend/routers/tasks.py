from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from backend.models.task_schemas import TaskCreate, TaskUpdate, TimerUpdate, TaskResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service, task_service

router = APIRouter(prefix="/tasks", tags=["Tasks"])

@router.post("", response_model=TaskResponse, status_code=status.HTTP_201_CREATED)
def create_task(task_in: TaskCreate, current_user: UserResponse = Depends(auth_service.get_current_user)):
    """Creates a new task persistently in SQLite."""
    try:
        return task_service.create_task(task_in, current_user.user_id)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create task: {str(e)}")

@router.get("", response_model=List[TaskResponse])
def get_tasks(
    status: Optional[str] = Query(None, description="Filter by status: pending, completed, all"),
    priority: Optional[str] = Query(None, description="Filter by priority: Low, Medium, High, all"),
    since: Optional[str] = Query(None, description="Incremental sync cursor"),
    current_user: UserResponse = Depends(auth_service.get_current_user),
):
    """Retrieves tasks with optional filtering and sync cursor."""
    try:
        return task_service.get_tasks(current_user.user_id, status=status, priority=priority, since=since)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch tasks: {str(e)}")

@router.get("/{task_id}", response_model=TaskResponse)
def get_task(task_id: str, current_user: UserResponse = Depends(auth_service.get_current_user)):
    """Retrieves a single task by its unique ID."""
    task = task_service.get_task_by_id(task_id, current_user.user_id)
    if not task:
        raise HTTPException(status_code=404, detail=f"Task '{task_id}' not found.")
    return task

@router.put("/{task_id}", response_model=TaskResponse)
def update_task(task_id: str, task_in: TaskUpdate, current_user: UserResponse = Depends(auth_service.get_current_user)):
    """Updates an existing task's fields in SQLite."""
    updated = task_service.update_task(task_id, task_in, current_user.user_id)
    if not updated:
        raise HTTPException(status_code=404, detail=f"Task '{task_id}' not found.")
    return updated

@router.delete("/{task_id}", status_code=status.HTTP_200_OK)
def delete_task(task_id: str, current_user: UserResponse = Depends(auth_service.get_current_user)):
    """Permanently deletes a task by ID from SQLite."""
    success = task_service.delete_task(task_id, current_user.user_id)
    if not success:
        raise HTTPException(status_code=404, detail=f"Task '{task_id}' not found.")
    return {"message": "Task successfully deleted", "task_id": task_id}

@router.patch("/{task_id}/complete", response_model=TaskResponse)
def toggle_complete(task_id: str, current_user: UserResponse = Depends(auth_service.get_current_user)):
    """Toggles task status between pending and completed."""
    toggled = task_service.toggle_complete_task(task_id, current_user.user_id)
    if not toggled:
        raise HTTPException(status_code=404, detail=f"Task '{task_id}' not found.")
    return toggled

@router.post("/{task_id}/timer", response_model=TaskResponse)
def update_timer(task_id: str, timer_in: TimerUpdate, current_user: UserResponse = Depends(auth_service.get_current_user)):
    """Persists timer progress (start, pause, or stop) for a task."""
    updated = task_service.update_timer_state(task_id, timer_in, current_user.user_id)
    if not updated:
        raise HTTPException(status_code=404, detail=f"Task '{task_id}' not found.")
    return updated

