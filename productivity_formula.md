# CogniVoice Daily Productivity Formula

## 1. Formulas

### 1.1 Difficulty normalization

Task difficulty is recorded categorically as **Low**, **Medium**, or
**High**, then mapped to a numerical scale from 1 to 5:

\[ d_i =
```{=tex}
\begin{cases}
1 & \text{if difficulty is Low}\\
3 & \text{if difficulty is Medium}\\
5 & \text{if difficulty is High}
\end{cases}
```
\]

### 1.2 Difficulty-Adjusted Completion

\[ C_d = `\frac{\sum_{i=1}^{n}(E_i \times d_i \times p_i)}`{=tex}
{`\sum`{=tex}\_{i=1}\^{n}(E_i `\times `{=tex}d_i)} \]

### 1.3 Time Efficiency

\[ V_d =
`\min`{=tex}`\left`{=tex}(1,`\frac{\sum_{i=1}^{n}(E_i \times p_i)}`{=tex}
{`\sum`{=tex}\_{i=1}\^{n} A_i}`\right`{=tex}) \]

If total actual time is zero or has not been recorded, set (V_d=0). Do
not calculate a daily score when there are no valid daily task entries
or when the denominator of (C_d) is zero.

### 1.4 Final Daily Productivity Score

\[ `\boxed{PS_d = 100 \times (0.60C_d + 0.40V_d)}`{=tex} \]

The resulting score ranges from 0 to 100.

------------------------------------------------------------------------

## 2. Explanation of the Variables

  -----------------------------------------------------------------------
  Symbol                              Meaning
  ----------------------------------- -----------------------------------
  (PS_d)                              Daily productivity score for date
                                      (d), from 0 to 100

  (C_d)                               Difficulty-adjusted completion
                                      component, from 0 to 1

  (V_d)                               Time-efficiency component, from 0
                                      to 1

  \(n\)                               Number of daily task entries

  (E_i)                               Expected time allocated to daily
                                      task entry (i), in minutes

  (d_i)                               Normalized difficulty value: 1
                                      (Low), 3 (Medium), or 5 (High)

  (p_i)                               Fraction of the daily task entry
                                      completed, from 0 to 1

  (A_i)                               Actual time spent on daily task
                                      entry (i), in minutes
  -----------------------------------------------------------------------

### 2.1 Difficulty-Adjusted Completion ((C_d))

This component measures the proportion of the day's allocated work that
was completed, while giving greater weight to entries that have both a
larger expected time allocation and a higher difficulty rating.

For example, completing 50% of a high-difficulty task contributes more
to this component than completing 50% of an otherwise equivalent
low-difficulty task.

The difficulty values 1, 3, and 5 are a proposed ordinal mapping of the
three difficulty labels. They are design parameters, not universal
measurements of task difficulty.

### 2.2 Time Efficiency ((V_d))

This component compares the expected-time equivalent of completed work
with the actual time spent.

The numerator, (`\sum`{=tex}(E_i `\times `{=tex}p_i)), estimates how
much allocated work was completed, expressed in expected minutes. The
denominator, (`\sum `{=tex}A_i), is the actual time spent on those daily
entries.

The result is capped at 1, so time efficiency cannot contribute more
than 100%. This cap prevents unusually fast completion from creating an
unbounded score.

### 2.3 Final Score ((PS_d))

The final score combines the two components:

-   **60% Difficulty-Adjusted Completion:** prioritizes completing the
    day's allocated work while accounting for task difficulty.
-   **40% Time Efficiency:** rewards completing allocated work with less
    actual time.

The 60:40 weighting is a proposed model choice. It should be documented
as such and evaluated through sensitivity analysis or empirical
validation; it is not an established universal productivity standard.

------------------------------------------------------------------------

## 3. Score-to-Label Mapping

Use the following proposed thresholds to convert the numerical daily
productivity score into a productivity label:

    Daily productivity score Label
  -------------------------- ---------
                    0--49.99 Low
                     50--100 Optimal

-   **Low:** The user completed a relatively small proportion of the
    difficulty-adjusted allocated work, had low time efficiency, or
    both.
-   **Optimal:** The user's combined completion and time-efficiency
    score reached the defined target range.

These thresholds are initial product-design thresholds and should be
validated against observed usage data. "Optimal" means that the score
meets the system's chosen target; it does not mean that the user's
productivity is objectively optimal in every context.

### Important: Burnout is not a productivity-score label

CogniVoice calculates productivity independently from voice-based stress
detection. Therefore, the productivity score must not produce a
**Burnout** label. A low productivity score alone cannot establish
burnout, and stress results must not be used to change the productivity
score or its label.

Keep the outputs separate:

-   **Productivity module:** numerical productivity score and its
    productivity label (**Low** or **Optimal**).
-   **Stress module:** independent voice-based stress classification
    (**Low**, **Medium**, or **High**).

Do not infer burnout from either output alone.

------------------------------------------------------------------------

## 4. Calculation and Data Rules

1.  Calculate the score separately for each date using only that date's
    daily task entries.
2.  Each daily task entry must have an allocated expected time in
    minutes.
3.  Store completion as a percentage (0--100) and convert it to a
    fraction (0--1) before calculation.
4.  Calculate actual time from the work sessions associated with that
    daily task entry, or from an equivalent recorded duration. Avoid
    counting the same time twice.
5.  Use the difficulty of the task or subtask represented by the daily
    entry.
6.  For work spread across multiple days, create a separate daily entry
    for each day's portion. Each entry has its own allocated time,
    actual time, and completion fraction.
7.  Do not include a parent task in the daily calculation when its
    subtasks or daily portions are already included. This prevents
    double-counting.
8.  If there are no valid daily task entries, return no score (`null`),
    not zero.
9.  If actual time is missing or zero, use the defined zero-efficiency
    fallback rather than dividing by zero.
10. Keep stress detection completely separate from productivity
    calculation and score-to-label mapping.
