from typing import Optional, Tuple
from backend.database import get_db_connection
from backend.models.dashboard_schemas import DashboardResponse

# Productivity formula logic code goes here
def compute_productivity_formula(
    total_tasks: int,
    completed_tasks: int,
    pending_tasks: int,
    completion_rate: float,
    avg_difficulty: float = 2.0,
    total_elapsed_seconds: int = 0,
) -> Tuple[str, Optional[float]]:
    """
    Placeholder calculation for the user's upcoming productivity formula.
    
    NOTE: As per project requirements:
    - The actual productivity formula will be provided by the user later.
    - We do NOT fabricate a fake productivity score or label.
    - Clearly marks the productivity label as pending formula integration.
    """
    productivity_label = "Formula Pending (Awaiting User Formula)"
    productivity_score = None
    return productivity_label, productivity_score


def get_dashboard_statistics() -> DashboardResponse:
    """
    Retrieves task statistics from SQLite and computes dashboard metrics.
    """
    with get_db_connection() as conn:
        cursor = conn.cursor()
        
        # Total counts
        cursor.execute("SELECT COUNT(*) FROM tasks")
        total_tasks = cursor.fetchone()[0] or 0
        
        cursor.execute("SELECT COUNT(*) FROM tasks WHERE status = 'completed'")
        completed_tasks = cursor.fetchone()[0] or 0
        
        cursor.execute("SELECT COUNT(*) FROM tasks WHERE status = 'pending'")
        pending_tasks = cursor.fetchone()[0] or 0
        
        # Status distribution
        cursor.execute("SELECT status, COUNT(*) FROM tasks GROUP BY status")
        status_rows = cursor.fetchall()
        status_dist = {row[0]: row[1] for row in status_rows}
        
        # Priority distribution
        cursor.execute("SELECT priority, COUNT(*) FROM tasks GROUP BY priority")
        priority_rows = cursor.fetchall()
        priority_dist = {row[0]: row[1] for row in priority_rows}
        
        # Completion percentage
        completion_percentage = 0.0
        if total_tasks > 0:
            completion_percentage = round((completed_tasks / total_tasks) * 100.0, 1)
            
        # Total elapsed seconds
        cursor.execute("SELECT SUM(elapsed_seconds) FROM tasks")
        total_elapsed = cursor.fetchone()[0] or 0
        
        # Average difficulty weight
        cursor.execute("SELECT AVG(difficulty_weight) FROM tasks")
        avg_diff = cursor.fetchone()[0] or 2.0

    # Call the dedicated formula function
    prod_label, prod_score = compute_productivity_formula(
        total_tasks=total_tasks,
        completed_tasks=completed_tasks,
        pending_tasks=pending_tasks,
        completion_rate=completion_percentage,
        avg_difficulty=float(avg_diff),
        total_elapsed_seconds=int(total_elapsed),
    )

    return DashboardResponse(
        total_tasks=total_tasks,
        completed_tasks=completed_tasks,
        pending_tasks=pending_tasks,
        completion_percentage=completion_percentage,
        productivity_label=prod_label,
        productivity_score=prod_score,
        status_distribution=status_dist,
        priority_distribution=priority_dist,
    )

