/* Probe optional PDF decoding with independent, known-good input. A broken
   generated PDF must fail its assertion, not disable the assertion. */
#import <Foundation/Foundation.h>
#import <AppKit/NSPDFImageRep.h>

static NSData *
knownGoodPDF(void)
{
  NSMutableData *data = [NSMutableData data];
  NSArray *objects = [NSArray arrayWithObjects:
    @"1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n",
    @"2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n",
    @"3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 100 100] /Resources << >> >>\nendobj\n", nil];
  NSUInteger offsets[3], xref, i;
  NSString *text;

  [data appendData: [@"%PDF-1.4\n" dataUsingEncoding: NSASCIIStringEncoding]];
  for (i = 0; i < 3; i++)
    {
      offsets[i] = [data length];
      [data appendData: [[objects objectAtIndex: i]
        dataUsingEncoding: NSASCIIStringEncoding]];
    }
  xref = [data length];
  [data appendData: [@"xref\n0 4\n0000000000 65535 f \n"
    dataUsingEncoding: NSASCIIStringEncoding]];
  for (i = 0; i < 3; i++)
    {
      text = [NSString stringWithFormat: @"%010lu 00000 n \n",
        (unsigned long)offsets[i]];
      [data appendData: [text dataUsingEncoding: NSASCIIStringEncoding]];
    }
  text = [NSString stringWithFormat:
    @"trailer\n<< /Size 4 /Root 1 0 R >>\nstartxref\n%lu\n%%%%EOF\n",
    (unsigned long)xref];
  [data appendData: [text dataUsingEncoding: NSASCIIStringEncoding]];
  return data;
}

static BOOL
canDecodePDF(void)
{
  static BOOL probed = NO, available = NO;

  if (!probed)
    {
      NSPDFImageRep *probe = [[NSPDFImageRep alloc] initWithData: knownGoodPDF()];
      available = [probe pageCount] == 1;
      RELEASE(probe);
      probed = YES;
    }
  return available;
}

static void
checkPDFPageCount(NSData *data, NSUInteger expected)
{
  START_SET("PDF physical page count")
  if (!canDecodePDF())
    SKIP("optional PDF decoding is unavailable; rendering checks still run");
  NSPDFImageRep *pdf = [[NSPDFImageRep alloc] initWithData: data];
  PASS([pdf pageCount] == expected,
       "generated PDF has the expected physical page count (%lu)",
       (unsigned long)expected);
  RELEASE(pdf);
  END_SET("PDF physical page count")
}
