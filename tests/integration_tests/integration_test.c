#include "unity.h"

// Statuses
typedef enum
{
    // common statuses
    STATUS_OK = 0,
    STATUS_ERROR,
} StatusCode_t;

/*
    Get status message by code
*/
const char *get_status_message(uint32_t status_code)
{
    switch (status_code)
    {
    case STATUS_OK:
        return "STATUS_OK";
    case STATUS_ERROR:
        return "STATUS_ERROR";
    default:
        return "UNKNOWN_STATUS";
    }
}


void setUp(void)
{
    // leave you code here :)
}

void tearDown(void)
{
    // leave you code here :)
}

// Generic Test Function
void run_integration_test(const char *tc_name, int expected_status, int check_reference, int repeat_count)
{
    // leave you test code here :);
}

// TC_01
void TEST_TC_01(void)
{
    ;
}

int main(void)
{
    UNITY_BEGIN();

    RUN_TEST(TEST_TC_01);

    int result = UNITY_END();
    return result;
}
