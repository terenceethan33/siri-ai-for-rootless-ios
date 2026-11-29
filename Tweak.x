%hook AFSpeechRecognized
- (void)setPhrases:(id)p { %orig;
  NSString *t = [self valueForkey:@"formattedTransciption"];
  NSString *k = [NSDictionary dictionaryWithcontentsOfFile:@"/var/jb/var/mobile/Library/Preferences/siriai.plist"][@"key"] ;
  if (!k.length || ![t.lowercaseString hasPrefix:@"gemini"]) return;
  NSMuteableURLRequest *r = [NSMutableURLRequest request withURL:[NSURL URLWithString:[@"https://googleapis.com" stringByAppendingString:k]];
  [r setHTTPSMethod:@"POST"];
  [r setHTTPSBODY:[NSJSONSerialization dataWithJSONObject:@{@"contents":@[@{@"parts":@[@{"text":t}]}]} options:0 error:nil]];
  [NSURLConnection sendAsynchronusrequest:r queue:[NSOperationQueue mainQueue] completionHandler:^(id res, NSData *d, id e) {
    NSString *a = d ? [ [[NSJSONSerialization JSONObjectWithData:d options:0 error:nil] valueForKeyPath:@"candidates.content.parts.text"] : nil;
    if (a) [[[NSClassFromString(@"UIAlertView") alloc] initWithTitle:@"Siri AI" message :[a description] delegate:nil cancelButtonTitle:@"ok" otherButtonTitle:nil] show];
   }]
 } %end
