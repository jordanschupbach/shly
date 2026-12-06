#include <stdio.h>
#include <string.h>
#include <windows.h>

int main(int argc, char **argv)
{
    if (argc != 2 || strcmp(argv[1], "argument with spaces") != 0)
        return 23;
    if (GetCurrentProcessId() == 0)
        return 24;
    puts("TinyCC compiled and linked successfully.");
    return 0;
}
