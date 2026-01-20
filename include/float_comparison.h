#ifndef FLOAT_COMPARISON_H
#define FLOAT_COMPARISON_H

#include <math.h>
#include <stdbool.h>


// constants for calculation
#define ABS_TOL 1e-6
#define REL_TOL 1e-6

#define TOLERANCE(A,B) fmax(ABS_TOL, (REL_TOL * fmax(fabs(A), fabs(B))))

static inline bool is_eq(double a, double b)
{       
    return fabs(a - b) <= TOLERANCE(a,b);
}

static inline bool is_less(double a, double b)
{
    return a < (b - TOLERANCE(a,b));
}

static inline bool is_less_eq(double a, double b)
{
    return a <= (b + TOLERANCE(a,b));
}

static inline bool is_great(double a, double b)
{
    return a > (b + TOLERANCE(a,b));
}

static inline bool is_great_eq(double a, double b)
{
    return a >= (b - TOLERANCE(a,b));
}

#endif // FLOAT_COMPARISON_H