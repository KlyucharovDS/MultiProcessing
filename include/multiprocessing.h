#ifndef MULTIPROCESSING_H
#define MULTIPROCESSING_H

#include "app_state.h"
#include "common.h"
#include "constants.h"

#define MAX_CORES 255u
#define MIN_CORES 1u
// Function pointer type for the worker logic
typedef void (*WorkerFunc_t)(Result_t *worker_result);

/*
    detect the number of available cores, clamped to [1, MAX_CORES].
 */
uint8_t detect_cores(void);

/*
    Runs a parallel processing phase.
    This function orchestrates the creation of pipes, forking of worker processes,
    execution of the worker function, reading of results, and aggregation of the best solution.

    Parameters:
        - n_cores Number of cores/workers to use.
        - worker_func The function to run in the child process.
        - result_data Pointer to the current best solution. Will be updated if a better solution is found.
    Return:
        - STATUS_OK on success, or an error code (e.g., STATUS_PROCESSING_ERROR).
 */
StatusCode_t run_parallel_phase(uint8_t n_cores, WorkerFunc_t worker_func, Result_t *result);

#endif // MULTIPROCESSING_H
