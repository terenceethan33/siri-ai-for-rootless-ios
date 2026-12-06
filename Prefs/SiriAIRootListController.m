#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <spawn.h>

extern char **environ;

static NSString *const kSiriAIPrefsDomain = @"com.terenceethan33.siriai";

@interface SiriAIRootListController : PSListController
@end

@implementation SiriAIRootListController

- (NSArray *)specifiers {
	if (!_specifiers) {
		_specifiers = [[self loadSpecifiersFromPlistName:@"Root" target:self] retain];
	}
	return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
	NSString *key = [specifier propertyForKey:@"key"];
	id fallback = [specifier propertyForKey:@"default"];
	if (!key) {
		return fallback ?: @"";
	}

	CFPreferencesAppSynchronize((CFStringRef)kSiriAIPrefsDomain);
	id value = (id)CFPreferencesCopyAppValue((CFStringRef)key, (CFStringRef)kSiriAIPrefsDomain);
	if (!value) {
		return fallback ?: @"";
	}
	return [value autorelease];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
	NSString *key = [specifier propertyForKey:@"key"];
	if (!key) {
		return;
	}

	id safeValue = value;
	if ([specifier cellType] == PSEditTextCell && !safeValue) {
		safeValue = @"";
	}

	CFPreferencesSetAppValue((CFStringRef)key, (CFPropertyListRef)safeValue, (CFStringRef)kSiriAIPrefsDomain);
	CFPreferencesAppSynchronize((CFStringRef)kSiriAIPrefsDomain);
	[super setPreferenceValue:safeValue specifier:specifier];
}

- (void)respring {
	pid_t pid = 0;
	const char *args[] = {"killall", "-9", "SpringBoard", NULL};
	if (posix_spawn(&pid, "/var/jb/usr/bin/killall", NULL, NULL, (char *const *)args, environ) != 0) {
		const char *fallbackArgs[] = {"killall", "-9", "SpringBoard", NULL};
		posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char *const *)fallbackArgs, environ);
	}
}

@end
