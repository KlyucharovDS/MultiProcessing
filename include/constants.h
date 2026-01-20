#ifndef CONSTANTS_H
#define CONSTANTS_H

typedef enum
{
    // common statuses
    STATUS_OK = 0,
    STATUS_ERROR,

    // multiprocessing problem
    STATUS_MEMORY_PROBLEM,
    STATUS_CREATING_PIPE_ERROR,
    STATUS_CHILDREN_PROCESS_RETURN_INCORRECT_RESULT,
    STATUS_CHILDREN_PROCESS_KILLED,

    COUNT_OF_STATUSES,
} StatusCode_t;

/*
    If compile time error cause here. The StatusCode_t has more then 255 statuses, what may lead to the unexpected error
    in runtime
 */

static inline void test_function(void)
{
    char check_limit_statuses[(COUNT_OF_STATUSES <= 256) ? 1 : (-1)];
    check_limit_statuses[0]++;
}

#endif // CONSTANTS_H
