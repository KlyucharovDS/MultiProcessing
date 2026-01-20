# Prerequisites
## 1. Install addition applications into OS
1.    Linux x64
2. 
    ```bash
    sudo apt update
    ```
3. 
    ```bash 
    sudo apt install build-essential gdb cppcheck gcc
    ```
---

## 2. Install extentions for VSCode:
```bash
cat vscode_extensions.txt | xargs -L 1 code --install-extension
```

## 3. Structure of the Template Project

```bash
tree -A
```
```.
├── compile_flags.txt
├── docs
├── include
│   ├── common.h
│   ├── constants.h
│   ├── float_comparison.h
│   └── processing.h
├── Makefile
├── project.cppcheck
├── Readme.md
├── Requirements for this project.md
├── source
│   ├── main.c
│   └── processing.c
├── tests
│   ├── include
│   │   └── unity_config.h
│   ├── integration_tests
│   │   └── integration_test.c
│   └── unit_tests
├── third_party
│   ├── fff
│   │   └── fff.h
│   └── unity
│       ├── unity.c
│       ├── unity.h
│       └── unity_internals.h
└── vscode_extensions.txt 
```



