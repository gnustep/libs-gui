/* Tests that the RTF converter keeps the document information (title,
 * author, subject, keywords, comment, company, copyright) and the read-only
 * flag when an attributed string is written as RTF and read back, and that
 * none of it ends up in the text.
 */
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSData.h>
#include <Foundation/NSDictionary.h>
#include <Foundation/NSValue.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSAttributedString.h>

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSAttributedString *text;
  NSAttributedString *read;
  NSDictionary *info;
  NSDictionary *readInfo = nil;
  NSData *rtf;
  NSString *rtfString;

  START_SET("RTF document information")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        {
          SKIP("It looks like GNUstep backend is not yet installed")
        }
    }
  NS_ENDHANDLER

  text = [[[NSAttributedString alloc] initWithString: @"Body text"]
           autorelease];
  info = [NSDictionary dictionaryWithObjectsAndKeys:
    @"A Title", NSTitleDocumentAttribute,
    @"Jane {Doe}", NSAuthorDocumentAttribute,
    @"Tests", NSSubjectDocumentAttribute,
    [NSArray arrayWithObjects: @"rtf", @"info", nil], NSKeywordsDocumentAttribute,
    @"Grüße 日本", NSCommentDocumentAttribute,
    @"Example Inc.", NSCompanyDocumentAttribute,
    @"2026", NSCopyrightDocumentAttribute,
    [NSNumber numberWithInt: 1], NSReadOnlyDocumentAttribute,
    nil];

  rtf = [text RTFFromRange: NSMakeRange(0, [text length])
        documentAttributes: info];
  rtfString = [[[NSString alloc] initWithData: rtf
                                     encoding: NSASCIIStringEncoding]
                autorelease];
  PASS([rtfString rangeOfString: @"{\\info{\\title A Title}"].location
       != NSNotFound, "the title is written in the info group");
  PASS([rtfString rangeOfString: @"\\readonlydoc1"].location != NSNotFound,
       "the read-only flag is written");

  read = [[[NSAttributedString alloc] initWithRTF: rtf
                               documentAttributes: &readInfo] autorelease];
  PASS_EQUAL([read string], @"Body text",
             "the information does not become text");
  PASS_EQUAL([readInfo objectForKey: NSTitleDocumentAttribute], @"A Title",
             "the title is read back");
  PASS_EQUAL([readInfo objectForKey: NSAuthorDocumentAttribute], @"Jane {Doe}",
             "braces in a value are read back");
  PASS_EQUAL([readInfo objectForKey: NSSubjectDocumentAttribute], @"Tests",
             "the subject is read back");
  PASS_EQUAL([readInfo objectForKey: NSKeywordsDocumentAttribute],
             ([NSArray arrayWithObjects: @"rtf", @"info", nil]),
             "the keywords are read back as a list");
  PASS_EQUAL([readInfo objectForKey: NSCommentDocumentAttribute],
             @"Grüße 日本",
             "a comment outside ASCII is read back");
  PASS_EQUAL([readInfo objectForKey: NSCompanyDocumentAttribute], @"Example Inc.",
             "the company is read back");
  PASS_EQUAL([readInfo objectForKey: NSCopyrightDocumentAttribute], @"2026",
             "the copyright is read back");
  PASS([[readInfo objectForKey: NSReadOnlyDocumentAttribute] intValue] == 1,
       "the read-only flag is read back");

  rtf = [text RTFFromRange: NSMakeRange(0, [text length])
        documentAttributes: [NSDictionary dictionary]];
  rtfString = [[[NSString alloc] initWithData: rtf
                                     encoding: NSASCIIStringEncoding]
                autorelease];
  PASS([rtfString rangeOfString: @"\\info"].location == NSNotFound
       && [rtfString rangeOfString: @"\\readonlydoc"].location == NSNotFound,
       "a document without information writes none");

  END_SET("RTF document information")

  DESTROY(arp);
  return 0;
}
