# ------------------------Check environment-----------------------
# check make version
REQUIRED_MAKE_VERSION := 4.3
ifneq ($(firstword $(sort $(MAKE_VERSION) $(REQUIRED_MAKE_VERSION))),$(REQUIRED_MAKE_VERSION))
    $(error Critical Error: GNU Make $(REQUIRED_MAKE_VERSION) or higher is required. Current version is $(MAKE_VERSION))
endif

# Check gcc version
REQUIRED_GCC_VERSION := 11.0
CURRENT_GCC_VER := $(shell $(CC) -dumpfullversion -dumpversion)
GCC_CHECK := $(shell if [ "$$(printf '%s\n' $(REQUIRED_GCC_VERSION) $(CURRENT_GCC_VER) | sort -V | head -n1)" = "$(REQUIRED_GCC_VERSION)" ]; then echo "OK"; else echo "FAIL"; fi)

ifneq ($(GCC_CHECK),OK)
    $(error Critical Error: GCC version $(REQUIRED_GCC_VERSION)+ is required. Found version $(CURRENT_GCC_VER))
endif

.SUFFIXES:

# ---------------------If environment is OK, then compile and assemble application --------------
TARGET_NAME:=your_application
TST_TARGET_NAME:= Test_$(TARGET_NAME)
LDLIBS:= -lm

BUILD_DIR:= build
SRC_DIR:= source
INCLUDE_DIR:= include

BIN_DIR:= bin
OBJ_DIR:= obj
RELEASE_DIR:=release
DEBUG_DIR:=debug

# --------- folders for TEST --------------------
TST_DIR:=tests
TST_SRC_DIR:=$(TST_DIR)/$(SRC_DIR)
TST_INC_DIR:=$(TST_DIR)/$(INCLUDE_DIR)

# ----- folders for TEST FRAMEWORKS -------------
THIRD_PARTY_DIR := third_party
UNITY := $(THIRD_PARTY_DIR)/unity
FFF := $(THIRD_PARTY_DIR)/fff

#-------- folders for RELEASE target-------------
BUILD_DIR_RELEASE:=$(BUILD_DIR)/$(RELEASE_DIR)
BIN_DIR_RELEASE:=$(BUILD_DIR_RELEASE)/$(BIN_DIR)
OBJ_DIR_RELEASE:=$(BUILD_DIR_RELEASE)/$(OBJ_DIR)
TARGET_RELEASE:= $(BIN_DIR_RELEASE)/$(TARGET_NAME)

#-------- folders for DEBUG target----------------
BUILD_DIR_DEBUG:=$(BUILD_DIR)/$(DEBUG_DIR)
BIN_DIR_DEBUG:=$(BUILD_DIR_DEBUG)/$(BIN_DIR)
OBJ_DIR_DEBUG:= $(BUILD_DIR_DEBUG)/$(OBJ_DIR)
TARGET_DEBUG:= $(BIN_DIR_DEBUG)/$(TARGET_NAME)

#-------- folders for TEST target------------------
BUILD_DIR_TST:=$(BUILD_DIR)/$(TST_DIR)
BIN_DIR_TST:=$(BUILD_DIR_TST)/$(BIN_DIR)
OBJ_DIR_TST:= $(BUILD_DIR_TST)/$(OBJ_DIR)
TARGET_TST:= $(BIN_DIR_TST)/$(TST_TARGET_NAME)

# dependences
SOURCES := $(wildcard $(SRC_DIR)/*.c)
UNITY_SRC := $(wildcard $(UNITY)/*.c)
TST_SOURCES := $(wildcard $(TST_SRC_DIR)/*.c) $(SOURCES) $(UNITY_SRC)
TST_EXCLUDE := $(SRC_DIR)/main.c
TESTS := $(filter-out $(TST_EXCLUDE), $(TST_SOURCES))


OBJECTS_DEBUG = $(patsubst $(SRC_DIR)/%.c, $(OBJ_DIR_DEBUG)/%.o, $(SOURCES))
OBJECTS_RELEASE = $(patsubst $(SRC_DIR)/%.c, $(OBJ_DIR_RELEASE)/%.o, $(SOURCES))
OBJECTS_TESTS = $(addprefix $(OBJ_DIR_TST)/, $(notdir $(TESTS:.c=.o))) 

DEPS_DEBUG := $(OBJECTS_DEBUG:.o=.d)
DEPS_RELEASE := $(OBJECTS_RELEASE:.o=.d)
DEPS_TEST := $(OBJECTS_TESTS:.o=.d)
# ---------------COMPILER FLAGS-------------------
CC:=gcc

C_STANDARD := -std=c99

# Flags are common for all targets
COMMON_FLAGS = -D_POSIX_C_SOURCE=200809L# enable the POSIX.1-2008 standard
COMMON_FLAGS += -I$(INCLUDE_DIR)

PARANOID_STATIC_FLAGS := \
	-Wvla \
	-Wfloat-equal \
	-Wcast-qual \
	-Wcast-align \
	-Wstrict-aliasing \
	-fstrict-aliasing \
	-Wstrict-prototypes \
	-Wold-style-definition \
	-Wmissing-prototypes \
	-Wmissing-declarations \
	-Wduplicated-cond \
	-Wduplicated-branches \
	-Wstack-usage=2048

# Debug: Strict + Sanitizers + Analysis
BASE_FLAGS_DEBUG= \
	$(COMMON_FLAGS) \
	-Wall \
	-Wextra \
	-Werror \
	-Wpedantic \
	-Wshadow \
	-Wconversion \
	-Wlogical-op \
	-Wundef \
	-Wformat=2 \
	-Wdouble-promotion \
	$(PARANOID_STATIC_FLAGS) \
	-MMD \
	-MP

# Release: Default Settings (see README.md)
BASE_FLAGS_RELEASE= \
	$(COMMON_FLAGS) \
	-O2

ANALYZER_FLAGS := -fanalyzer
SANITIZER_FLAGS := -fsanitize=address,undefined

TST_FLAGS:= -I$(SRC_DIR) -I$(TST_INC_DIR) -I$(UNITY) -I$(FFF) -Dgetchar=TEST_getchar -Dungetc=TEST_ungetc -Dfeof=TEST_feof -DTEST_BUILD

vpath %.c $(SRC_DIR) $(TST_SRC_DIR) $(UNITY)

CFLAGS_UNITY := $(C_STANDARD) -g3 -O0 $(TST_FLAGS)
CFLAGS_TEST := $(C_STANDARD) -g3 -O0 $(TST_FLAGS) -I$(INCLUDE_DIR) -MMD -MP -mcmodel=medium

#-------compiling debug flags-------------------
CFLAGS_DEBUG:= \
    $(C_STANDARD) \
    $(BASE_FLAGS_DEBUG) \
    $(ANALYZER_FLAGS) \
    $(SANITIZER_FLAGS) \
	-g3 -O0

# ------compiling release flags-------------------
CFLAGS_RELEASE:= \
    $(C_STANDARD) \
    $(BASE_FLAGS_RELEASE) 

#----------------LINKING FLAGS-------------------

#--------linking debug flags-------------------
LD_FLAGS_DEBUG := \
		$(SANITIZER_FLAGS) \
		-g 
		

# ------linking release flags-------------------
HARDENING_LDFLAGS:= -Wl,-z,relro,-z,now

LD_FLAGS_RELEASE :=	 
		 

#------------------------------------------------------------------		

# LIST_FILES = @tree # @ls -lRh
LIST_FILES_ENH = @tree -D -h -c --dirsfirst -C -t --du 

# ---------COMPILING TARGETS---------------
.PHONY: all debug release clean clean_release clean_debug env _create_test_dirs

#default
all: release 

# create the environment
env: 
	@echo -n "\nCreating project environment..."
	@mkdir -p $(SRC_DIR)
	@mkdir -p $(INCLUDE_DIR)
	@mkdir -p $(TST_DIR)
	# release dirs
	@mkdir -p $(BUILD_DIR_RELEASE)
	@mkdir -p $(BIN_DIR_RELEASE)
	@mkdir -p $(OBJ_DIR_RELEASE)
	# debug dirs
	@mkdir -p $(BUILD_DIR_DEBUG)
	@mkdir -p $(BIN_DIR_DEBUG)
	@mkdir -p $(OBJ_DIR_DEBUG)
	# tests dirs
	@mkdir -p $(BUILD_DIR_TST)
	@mkdir -p $(BIN_DIR_TST)
	@mkdir -p $(OBJ_DIR_TST)
	@mkdir -p $(TST_SRC_DIR)
	@mkdir -p $(TST_INC_DIR)

	@echo "Environment created. Starter files added."
	@echo "Run 'make debug' or 'make release' to build."
	@echo -n "\nList of dirs:\n"
	$(LIST_FILES_ENH)

# DEBUG
$(OBJ_DIR_DEBUG)/%.o: $(SRC_DIR)/%.c
	@echo
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS_DEBUG) -MT $@ -g -c $< -o $@

debug: $(OBJECTS_DEBUG)
	@mkdir -p $(BUILD_DIR_DEBUG)
	@mkdir -p $(BIN_DIR_DEBUG)
	@mkdir -p $(OBJ_DIR_DEBUG)
	@echo -n "\nLinking [DEBUG] -> $(TARGET_DEBUG)\n"
	$(CC) $(LD_FLAGS_DEBUG) -o $(TARGET_DEBUG) $(OBJECTS_DEBUG) $(LDLIBS)

# RELEASE
$(OBJ_DIR_RELEASE)/%.o: $(SRC_DIR)/%.c
	@echo
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS_RELEASE) -c $< -o $@

release: $(OBJECTS_RELEASE)
	@mkdir -p $(BUILD_DIR_RELEASE)
	@mkdir -p $(BIN_DIR_RELEASE)
	@mkdir -p $(OBJ_DIR_RELEASE)
	@echo -n "\nLinking [RELEASE] -> $(TARGET_RELEASE)\n"
	$(CC) $(LD_FLAGS_RELEASE) -o $(TARGET_RELEASE) $(OBJECTS_RELEASE) $(LDLIBS)

# TESTS
_create_test_dirs:
	@mkdir -p $(BIN_DIR_TST) $(OBJ_DIR_TST) $(BUILD_DIR_TST)
	
$(OBJ_DIR_TST)/unity.o: $(UNITY)/unity.c
	@echo "Compiling Unity (Relaxed flags)..."
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS_UNITY) -c $< -o $@


$(OBJ_DIR_TST)/%.o: %.c
	@echo
	$(CC) $(CFLAGS_TEST) -MT $@ -g -c $< -o $@

# Separate objects for specific tests
TEST_INPUT_OBJ := 
TEST_STRAT_OBJ := 


test: _create_test_dirs $(OBJECTS_TESTS)
	@echo -n "\nLinking [TEST_INPUT] -> $(BIN_DIR_TST)/run_test_input\n"
	$(CC) $(LD_FLAGS_DEBUG) -o $(BIN_DIR_TST)/run_test_input $(TEST_INPUT_OBJ) $(LDLIBS)
	@echo -n "\nRunning Input Tests...\n"
	@$(BIN_DIR_TST)/run_test_input
	
	@echo -n "\nLinking [TEST_STRATEGIES] -> $(BIN_DIR_TST)/run_test_strategies\n"
	$(CC) $(LD_FLAGS_DEBUG) -o $(BIN_DIR_TST)/run_test_strategies $(TEST_STRAT_OBJ) $(LDLIBS)
	@echo -n "\nRunning Strategies Tests...\n"
	@$(BIN_DIR_TST)/run_test_strategies
	@$(MAKE) integration_test

# Integration Test
INT_TST_OBJ := $(OBJ_DIR_TST)/integration_test.o $(OBJ_DIR_TST)/unity.o

$(OBJ_DIR_TST)/integration_test.o: tests/integration/integration_test.c
	@echo -n "\nCompiling Integration Test Runner..."
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS_RELEASE) -I$(UNITY) -I$(INCLUDE_DIR) -c $< -o $@

integration_test: release _create_test_dirs $(INT_TST_OBJ)
	@echo -n "\nRunning Python Test Generator..."
	@python3 tests/integration/generate_test_cases.py
	@echo -n "\nLinking [INTEGRATION_TEST] -> $(BIN_DIR_TST)/run_integration_test\n"
	$(CC) $(LD_FLAGS_RELEASE) -o $(BIN_DIR_TST)/run_integration_test $(INT_TST_OBJ) $(LDLIBS)
	@echo -n "\nRunning Integration Tests...\n"
	@$(BIN_DIR_TST)/run_integration_test

clean:
	@echo -n "\nCleaning DEBUG, RELEASE and TESTS compiled files\n"
	@rm -rf $(BUILD_DIR)

-include $(DEPS_DEBUG)
-include $(DEPS_RELEASE)
-include $(DEPS_TEST)

