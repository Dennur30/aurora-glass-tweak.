#import "AGPRootListController.h"
#import <rootless.h>
#import <spawn.h>

extern char **environ;

@implementation AGPRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)respring {
    pid_t pid;
    const char *path = ROOT_PATH("/usr/bin/sbreload");
    char *const args[] = { "sbreload", NULL };
    posix_spawn(&pid, path, NULL, NULL, args, environ);
}

@end
