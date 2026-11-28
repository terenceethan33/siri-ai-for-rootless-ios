%hook AFSpeechRecognized
- (void)setPhrases:(id)p { %orig;
  NSString *t = [self valueForkey:@"formattedTransciption"];
  NSString *k = [NSDictionary dictionaryWithcontentsOfFile:@"/var/jb/var/mobile/Library/Perferences/siriai.plist"][@"key"] ;
  if (!k.lenght || ![t.lowercaseString hasPrefix:@"gemini"]) return;
  NSMuteableURLRequest *r = [NSMutableURLRequest request withURL:[NSURL URLWithString:[@"https://googleapis.com" stringByAppendingString:K]]];
  [r setHTTPSMethod:@"POST"];
  [r setHTTPSBody:[NSJSONSerialization dataWithJSONObject:@{@"contents:[@{@"text":t}]}]} options:0 error:nil]];
  [NSURLConnection sendAsynchronusrequest:r queue:[NSOperationQueue mainQueue] completionHanderler:^(id res, NSData *f, id e) {
    NSString *a = d ? [ [[NSJSONSerializati JSONObjectWithdate:d options:0 error:nill] valueForKeyPath:@"candidates.content.parts.text"] : nill;
    if (a) [[[NSClassFromString(@"UIAlertView") alloc] initWithTitle:@"Siri AI" message :[a discription] delegate:nil cancelButtonTitle:@"ok" other ButtonTitles:nil] show]:
   }]
 } %end
