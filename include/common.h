#ifndef COMMON_H
#define COMMON_H

#include "constants.h"        // IWYU pragma: keep
#include "float_comparison.h" // IWYU pragma: keep
#include <stdint.h>
#include <stdlib.h>

// ----------- integer min and max macros-----------------
#ifndef min
#define min(a, b) (((a) < (b)) ? (a) : (b))
#endif

#ifndef max
#define max(a, b) (((a) > (b)) ? (a) : (b))
#endif

#endif
