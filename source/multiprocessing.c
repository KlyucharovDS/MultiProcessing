#include "multiprocessing.h"
#include "app_state.h"
#include "common.h"

#include <errno.h>
#include <signal.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

uint8_t detect_cores(void)
{
    long n_cores = sysconf(_SC_NPROCESSORS_ONLN);
    if (n_cores < MIN_CORES)
    {
        n_cores = MIN_CORES;
    }
    if (n_cores > (long)MAX_CORES)
    {
        n_cores = (long)MAX_CORES;
    }
    if (n_cores == MIN_CORES + 1)
    {
        // leave 1 core for OS
        n_cores = MIN_CORES;
    }
    else if (n_cores > (MIN_CORES + 1))
    {
        // leave 1..2 cores for OS
        n_cores -= (MIN_CORES + 1);
    }
    return (uint8_t)n_cores;
}

static void multiprocessing_cleanup_normal(int *pipes, pid_t *pids, Result_t *result, int *read_done)
{
    free(pipes);
    free(pids);
    free(result);
    free(read_done);
}

static void multiprocessing_cleanup_error(uint8_t n_cores, int *pipes, pid_t *pids, Result_t *result, int *read_done)
{
    // Terminate all children that were successfully spawned
    for (uint8_t i = 0; i < n_cores; i++)
    {
        if (pids[i] > 0)
        {
            (void)kill(pids[i], SIGTERM);
        }
    }
    // Wait for them to avoid zombies
    for (uint8_t i = 0; i < n_cores; i++)
    {
        if (pids[i] > 0)
        {
            int st;
            (void)waitpid(pids[i], &st, 0);
        }
    }
    // Close opened pipes
    for (uint8_t i = 0; i < n_cores; i++)
    {
        if (pids[i] > 0) // if process created, pipe created
        {
            (void)close(pipes[i * 2]);
        }
    }
    multiprocessing_cleanup_normal(pipes, pids, result, read_done);
}

StatusCode_t run_parallel_phase(uint8_t n_cores, WorkerFunc_t worker_func, Result_t *const result)
{
    // result_data must be valid and initialized by caller
    if (!result)
    {
        return STATUS_ERROR;
    }

    StatusCode_t status = STATUS_OK;
    Result_t *results = malloc(sizeof(Result_t) * n_cores);

    // File descriptors for parent-child communication
    int *pipes = malloc(sizeof(int) * n_cores * 2);
    // Tracks IDs of spawned workers for wait/kill
    pid_t *pids = malloc(sizeof(pid_t) * n_cores);
    // Flags to track if full result was read from pipe
    int *read_done = malloc(sizeof(int) * n_cores);

    // are allocations failed ?
    if (!pipes || !pids || !results || !read_done)
    {
        multiprocessing_cleanup_normal(pipes, pids, results, read_done);
        return STATUS_MEMORY_PROBLEM;
    }

    // Clear buffers
    memset(read_done, 0, sizeof(int) * n_cores);
    memset(pids, 0, sizeof(pid_t) * n_cores);

    // 1. Create Pipes and Fork
    for (uint8_t i = 0; i < n_cores; i++)
    {
        int pfd[2];
        if (pipe(pfd) == -1)
        {
            status = STATUS_CREATING_PIPE_ERROR;
            // goto cleanup_error;
            multiprocessing_cleanup_error(n_cores, pipes, pids, results, read_done);
            return status;
        }
        pipes[i * 2] = pfd[0];
        pipes[(i * 2) + 1] = pfd[1];

        // START A PROCESS!!!
        pid_t pid = fork();
        // Child
        if (pid == 0)
        {
            // Close all previous pipes in child to avoid fd leaks if they persist
            for (uint8_t k = 0; k < i; k++)
            {
                (void)close(pipes[k * 2]);     // read end
                (void)close(pipes[k * 2 + 1]); // write end (though usually parent closes write end, child inherits)
            }

            (void)close(pfd[0]); // Close read end
            if (worker_func)
            {
                worker_func(result);
            }
            // Ensure child exits and doesn't run parent cleanup code
            multiprocessing_cleanup_normal(pipes, pids, results, read_done);
            _exit(0);
        }
        // Parent
        else if (pid > 0)
        {
            pids[i] = pid;
            (void)close(pfd[1]); // Close write end
        }
        // Fork failed
        else
        {
            // Close the pipe we just created
            (void)close(pfd[0]);
            (void)close(pfd[1]);

            status = STATUS_CREATING_PIPE_ERROR;
            // goto cleanup_error;
            multiprocessing_cleanup_error(n_cores, pipes, pids, results, read_done);
            return status;
        }

        // There's no point in continuing if there is an error
        if (status != STATUS_OK)
        {
            return status;
        }
    }

    // 2. Read Results
    for (uint8_t i = 0; i < n_cores; i++)
    {
        uint8_t *ptr = (uint8_t *)&results[i];

        // how much data is left?
        size_t left = sizeof(Result_t);

        // deserialization result from pipe
        while (left > 0)
        {
            size_t r = read(pipes[i * 2], ptr, left);
            if (r < 0)
            {
                if (errno == EINTR)
                {
                    continue;
                }
                break;
            }
            if (r == 0)
            {
                break;
            }
            ptr += (size_t)r;
            left -= (size_t)r;
        }
        if (left == 0)
        {
            read_done[i] = 1;
        }
        (void)close(pipes[i * 2]);
    }

    // 3. Wait for Children
    for (uint8_t i = 0; i < n_cores; i++)
    {
        int status_pid;
        // Did a children process complete on its own?
        (void)waitpid(pids[i], &status_pid, 0);
        if (WIFEXITED(status_pid))
        {
            // Is return status was valid? (return x, exit(x), etc)
            if (WEXITSTATUS(status_pid))
            {
                status = STATUS_CHILDREN_PROCESS_RETURN_INCORRECT_RESULT;
            }
        }
        // Was killed
        else
        {
            status = STATUS_CHILDREN_PROCESS_KILLED;
        }
    }

    // --------- handling results -------------

    for (uint8_t i = 0; i < n_cores; i++)
    {
        // handling the results of processes could be here
    }
    multiprocessing_cleanup_normal(pipes, pids, results, read_done);
    return status;
}
