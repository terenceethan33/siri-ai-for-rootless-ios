#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>

#define PREFS_PATH @"/var/jb/var/mobile/Library/Preferences/com.terenceethan33.siriai.plist"

static NSString *getGeminiAPIKey(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:PREFS_PATH];
    return prefs[@"apiKey"] ?: @"";
}

static NSString *getGeminiModel(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:PREFS_PATH];
    NSString *model = prefs[@"model"];
    return (model && model.length > 0) ? model : @"gemini-2.5-flash";
}

static BOOL isTweakEnabled(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:PREFS_PATH];
    if (!prefs || prefs[@"enabled"] == nil) return YES;
    return [prefs[@"enabled"] boolValue];
}

// Keeps easy local commands on Apple Siri servers
static BOOL isNativeSiriCommand(NSString *query) {
    if (!query || query.length == 0) return YES;
    NSString *lower = [query lowercaseString];
    
    NSArray *nativeKeywords = @[
        @"timer", @"alarm", @"stopwatch", @"wake me up", @"remind me", @"reminder",
        @"call ", @"dial ", @"facetime", @"text ", @"message ", @"send a message",
        @"volume", @"brightness", @"wifi", @"wi-fi", @"bluetooth", @"flashlight", @"torch",
        @"airplane mode", @"do not disturb", @"low power mode", @"screenshot",
        @"play ", @"pause", @"skip", @"next song", @"previous song", @"what song",
        @"open ", @"launch ", @"navigate", @"directions to", @"weather", @"temperature",
        @"battery", @"time is it", @"what time", @"date is it", @"what's the date"
    ];
    
    for (NSString *keyword in nativeKeywords) {
        if ([lower containsString:keyword]) {
            return YES;
        }
    }
    return NO;
}

static void speakResponse(NSString *text) {
    dispatch_async(dispatch_get_main_queue(), ^{
        AVSpeechSynthesizer *synthesizer = [[AVSpeechSynthesizer alloc] init];
        AVSpeechUtterance *utterance = [AVSpeechUtterance speechUtteranceWithString:text];
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate;
        [synthesizer speakUtterance:utterance];
    });
}

static void queryGeminiAPI(NSString *prompt, void (^completion)(NSString *reply)) {
    NSString *apiKey = getGeminiAPIKey();
    if (!apiKey || apiKey.length == 0) {
        completion(@"Please set your Gemini API key in Settings under SiriAI.");
        return;
    }
    
    NSString *model = getGeminiModel();
    NSString *urlString = [NSString stringWithFormat:@"https://generativelanguage.googleapis.com/v1beta/models/%@:generateContent?key=%@", model, apiKey];
    NSURL *url = [NSURL URLWithString:urlString];
    
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    
    NSString *systemPrompt = @"You are a concise voice assistant integrated into Siri on iOS. Answer clearly and briefly in plain text suitable for spoken audio without markdown formatting.";
    NSString *fullPrompt = [NSString stringWithFormat:@"%@\n\nUser Question: %@", systemPrompt, prompt];
    
    NSDictionary *bodyDict = @{
        @"contents": @[
            @{
                @"parts": @[
                    @{@"text": fullPrompt}
                ]
            }
        ]
    };
    
    NSError *jsonError = nil;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:bodyDict options:0 error:&jsonError];
    if (jsonError) {
        completion(@"Failed to encode request.");
        return;
    }
    request.HTTPBody = jsonData;
    
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error || !data) {
            completion(@"Network error reaching Gemini.");
            return;
        }
        
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        NSArray *candidates = json[@"candidates"];
        if (candidates.count > 0) {
            NSDictionary *content = candidates[0][@"content"];
            NSArray *parts = content[@"parts"];
            if (parts.count > 0) {
                NSString *reply = parts[0][@"text"];
                if (reply) {
                    completion(reply);
                    return;
                }
            }
        }
        
        NSDictionary *errDict = json[@"error"];
        if (errDict[@"message"]) {
            completion([NSString stringWithFormat:@"Gemini API error: %@", errDict[@"message"]]);
        } else {
            completion(@"Sorry, I couldn't get an answer from Gemini.");
        }
    }];
    [task resume];
}

%hook SASpeechRecognized
- (id)af_bestTextInterpretation {
    NSString *recognizedText = %orig;
    if (isTweakEnabled() && recognizedText.length > 0 && !isNativeSiriCommand(recognizedText)) {
        queryGeminiAPI(recognizedText, ^(NSString *reply) {
            speakResponse(reply);
            
            dispatch_async(dispatch_get_main_queue(), ^{
                UIWindow *keyWindow = nil;
                for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
                    if (scene.activationState == UISceneActivationStateForegroundActive) {
                        for (UIWindow *w in scene.windows) {
                            if (w.isKeyWindow) { keyWindow = w; break; }
                        }
                    }
                }
                if (keyWindow && keyWindow.rootViewController) {
                    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"SiriAI (Gemini)"
                                                                                   message:reply
                                                                            preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleDefault handler:nil]];
                    [keyWindow.rootViewController presentViewController:alert animated:YES completion:nil];
                }
            });
        });
    }
    return recognizedText;
}
%end
