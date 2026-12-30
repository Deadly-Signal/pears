// SPDX-License-Identifier: MIT
#import <AppKit/NSColorList.h>
#import <Foundation/NSString.h>
#import <Foundation/NSFileManager.h>

static BOOL CloseEnough(double left, double right)
{
    return left > right - 0.00001 && left < right + 0.00001;
}

int main(void)
{
    NSString *path = @"/tmp/pears-nscolorlist-catalog-fixture.clr";
    NSString *catalog = @"name,red,green,blue,alpha\n"
        @"Ocean,0.1,0.2,0.9,1\n"
        @"Sand,0.8,0.7,0.4\n";
    NSError *error = nil;
    if (![catalog writeToFile:path atomically:YES
                     encoding:NSUTF8StringEncoding error:&error])
        return 1;
    NSColorList *list = [[NSColorList alloc] initWithName:@"Catalog fixture"
        fromFile:path];
    if (list == nil || list.allKeys.count != 2 ||
        ![list.allKeys[0] isEqualToString:@"Ocean"] ||
        !CloseEnough([list colorWithKey:@"Ocean"].blueComponent, 0.9) ||
        !CloseEnough([list colorWithKey:@"Sand"].alphaComponent, 1.0))
        return 2;
    if ([NSColorList _colorListNamed:@"Catalog fixture"
        forDeviceType:@"printer"] != list)
        return 3;
    NSColorList *printerList = [[NSColorList alloc] initWithName:@"Catalog fixture"];
    [NSColorList _setColorList:printerList forDeviceType:@"printer"];
    if ([NSColorList _findColorListNamed:@"Catalog fixture"
        forDeviceType:@"printer"] != printerList)
        return 4;
    [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
    return 0;
}
