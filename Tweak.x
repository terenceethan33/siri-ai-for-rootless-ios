#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static NSString *const kPrefsDomain = @"com.terenceethan33.siriai";
static NSString *const kPrefsPath = @"/var/mobile/Library/Preferences/com.terenceethan33.siriai.plist";

static NSDictionary *loadSiriAIPrefs(void) {
    CFPreferencesAppSynchronize((CFStringRef)kPrefsDomain);
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    return dict ?: @{};
}

static BOOL isSiriAIEnabled(void) {
    NSDictionary *prefs = loadSiriAIPrefs();
    id val = prefs[@"enabled"];
    return val ? [val boolValue] : YES;
}

static NSString *getGeminiAPIKey(void) {
    NSDictionary *prefs = loadSiriAIPrefs();
    NSString *key = prefs[@"apiKey"];
    return [key stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
}

static NSString *getGeminiModel(void) {
    NSDictionary *prefs = loadSiriAIPrefs();
    NSString *model = [prefs[@"model"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (model.length == 0 ||
        [model isEqualToString:@"gemini-2.5-flash"] ||
        [model isEqualToString:@"gemini-2.5-flash-lite"]) {
        return @"gemini-3.5-flash-lite";
    }
    return model;
}

static BOOL isSimpleDeviceCommand(NSString *text) {
    NSString *lower = [text.lowercaseString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (lower.length == 0) return YES;

    NSArray *localPrefixes = @[
        @"set a timer", @"set timer", @"cancel timer", @"stop timer",
        @"set an alarm", @"set alarm", @"turn on", @"turn off",
        @"call ", @"dial ", @"text ", @"send a message",
        @"open ", @"launch ", @"play ", @"pause", @"resume",
        @"volume up", @"volume down", @"mute", @"brightness",
        @"what time is it", @"what's the weather", @"weather"
    ];

    for (NSString *prefix in localPrefixes) {
        if ([lower hasPrefix:prefix]) {
            return YES;
        }
    }
    return NO;
}

static NSString *queryGeminiSync(NSString *prompt) {
    NSString *apiKey = getGeminiAPIKey();
    if (apiKey.length == 0) {
        return @"SiriAI: No API key found. Open Settings > SiriAI and paste your Gemini API key.";
    }

    NSString *model = getGeminiModel();
    NSString *urlString = [NSString stringWithFormat:@"https://generativelanguage.googleapis.com/v1beta/models/%@:generateContent?key=%@", model, apiKey];
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) return @"SiriAI: Invalid Gemini URL.";

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 15.0;
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];

    NSDictionary *payload = @{
        @"systemInstruction": @{
            @"parts": @[@{@"text": @"You are SiriAI on iPhone. Answer clearly in 1 to 3 short spoken sentences with no markdown formatting."}]
        },
        @"contents": @[
            @{
                @"parts": @[@{@"text": prompt}]
            }
        ]
    };

    NSError *jsonErr = nil;
    NSData *bodyData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:&jsonErr];
    if (jsonErr || !bodyData) {
        return @"SiriAI: Request encoding failed.";
    }
    request.HTTPBody = bodyData;

    dispatch_semaphore_t sema = dispatch_semaphore_create(0);
    __block NSString *replyText = nil;

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            replyText = [NSString stringWithFormat:@"SiriAI network error: %@", error.localizedDescription];
        } else if (data) {
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            NSArray *candidates = json[@"candidates"];
            if ([candidates isKindOfClass:[NSArray class]] && candidates.count > 0) {
                NSArray *parts = candidates[0][@"content"][@"parts"];
                if ([parts isKindOfClass:[NSArray class]] && parts.count > 0) {
                    id textObj = parts[0][@"text"];
                    if ([textObj isKindOfClass:[NSString class]]) {
                        replyText = (NSString *)textObj;
                    }
                }
            }
            if (!replyText && [json[@"error"][@"message"] isKindOfClass:[NSString class]]) {
                replyText = [NSString stringWithFormat:@"Gemini API error: %@", json[@"error"][@"message"]];
            }
        }
        dispatch_semaphore_signal(sema);
    }];
    [task resume];
    dispatch_semaphore_wait(sema, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(16 * NSEC_PER_SEC)));

    return replyText ?: @"SiriAI: Empty response from Gemini.";
}

@interface AceObject : NSObject
@end

@interface SAUIAssistantUtteranceView : AceObject
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *speakableText;
@end

@interface SASUserUtterance : AceObject
- (NSString *)bestTextInterpretation;
@end

@interface AFConversation : NSObject
- (void)_addItemsForAceObjects:(id)objects type:(NSInteger)type dialogPhase:(id)phase asChildrenOfItemWithIdentifier:(id)identifier;
@end

@interface AFSpeechRecognition : NSObject
- (id)oneBestTranscript;
@end

static NSString *gPendingPrompt = nil;

%hook AFSpeechRecognition

- (id)oneBestTranscript {
    id transcript = %orig;
    if (isSiriAIEnabled() && [transcript isKindOfClass:[NSString class]]) {
        NSString *text = (NSString *)transcript;
        if (text.length > 0 && !isSimpleDeviceCommand(text)) {
            gPendingPrompt = [text copy];
        } else {
            gPendingPrompt = nil;
        }
    }
    return transcript;
}

%end

%hook AFConversation

- (void)_addItemsForAceObjects:(NSArray *)objects type:(NSInteger)type dialogPhase:(id)phase asChildrenOfItemWithIdentifier:(id)identifier {
    if (!isSiriAIEnabled() || objects.count == 0) {
        %orig;
        return;
    }

    for (id obj in objects) {
        if ([obj isKindOfClass:%c(SASUserUtterance)]) {
            NSString *spoken = [(SASUserUtterance *)obj bestTextInterpretation];
            if (spoken.length > 0 && !isSimpleDeviceCommand(spoken)) {
                gPendingPrompt = [spoken copy];
            } else {
                gPendingPrompt = nil;
            }
        }
    }

    if (gPendingPrompt.length > 0) {
        BOOL hasAssistantContent = NO;
        for (id obj in objects) {
            NSString *clsName = NSStringFromClass([obj class]);
            if (![obj isKindOfClass:%c(SASUserUtterance)] &&
                ([clsName containsString:@"Assistant"] ||
                 [clsName containsString:@"SayIt"] ||
                 [clsName containsString:@"WebSearch"] ||
                 [clsName containsString:@"Snippet"] ||
                 [clsName containsString:@"Utterance"])) {
                hasAssistantContent = YES;
                break;
            }
        }

        if (hasAssistantContent) {
            NSString *promptToAsk = [gPendingPrompt copy];
            gPendingPrompt = nil;

            NSString *geminiReply = queryGeminiSync(promptToAsk);
            SAUIAssistantUtteranceView *utterance = [[%c(SAUIAssistantUtteranceView) alloc] init];
            if (utterance) {
                utterance.text = geminiReply;
                utterance.speakableText = geminiReply;
                %orig(@[utterance], type, phase, identifier);
                return;
            }
        }
    }

    %orig;
}

%end
