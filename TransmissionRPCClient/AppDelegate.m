//
//  AppDelegate.m
//  TransmissionRPCClient
//
//  Created by Alexey Chechetkin on 23.06.15.
//  Copyright (c) 2015 Alexey Chechetkin. All rights reserved.
//

#import "AppDelegate.h"
#import "GlobalConsts.h"
#import "RPCServerConfigDB.h"
#import "RPCConnector.h"

@interface AppDelegate () <RPCConnectorDelegate>
@end

@implementation AppDelegate
{
    void (^_backgroundFetchCompletion)(UIBackgroundFetchResult);
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    [[RPCServerConfigDB sharedDB] loadDB];
    [application setMinimumBackgroundFetchInterval:UIApplicationBackgroundFetchIntervalMinimum];
    return YES;
}

- (void)finishBackgroundFetch:(UIBackgroundFetchResult)result
{
    void (^completion)(UIBackgroundFetchResult) = _backgroundFetchCompletion;
    _backgroundFetchCompletion = nil;
    if (completion)
        completion(result);
}

- (void)connector:(RPCConnector *)connector complitedRequestName:(NSString *)requestName withError:(NSString *)errorMessage
{
    [self finishBackgroundFetch:UIBackgroundFetchResultFailed];
}

- (void)gotAllTorrents:(TRInfos *)trInfos
{
    if( _backgroundFetchCompletion )
    {
        //NSLog(@"BackgroundFetch: got all torrents");
        
        // fetch is complite
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        NSArray *downIds = [defaults arrayForKey:USERDEFAULTS_BGFETCH_KEY_DOWNTORRENTIDS];

        // update current downloading torrents ids
        // in NSUserDefaults
        NSArray *curDownIds = trInfos.downloadingTorrents;
        
        //NSLog(@"curDownIds from NsUserDefaults: %i", (int)curDownIds.count );
        
        if( curDownIds && curDownIds.count > 0 )
        {
            //NSLog(@"Updating NsUserDefaults with curDownIds ...");
            
            NSMutableArray *downIds = [NSMutableArray array];
            
            for ( TRInfo* t in curDownIds )
                [downIds addObject:@(t.trId)];
            
            //NSLog( @"Setting updated array with Ids count :%i", (int)downIds.count );
            [defaults setObject:downIds forKey:USERDEFAULTS_BGFETCH_KEY_DOWNTORRENTIDS];
            [defaults synchronize];
        }
        else // there is no ids, remove key
        {
            [defaults removeObjectForKey:USERDEFAULTS_BGFETCH_KEY_DOWNTORRENTIDS];
            [defaults synchronize];
        }
        
        
        if( !downIds )
        {
            //NSLog(@"No previous downloading torrent ids found. Exit");
            // there is downIds - try to create new and return
            [self finishBackgroundFetch:UIBackgroundFetchResultNoData];
        }
        else
        {
            //NSLog(@"There are downloading torrents, %i ", (int)downIds.count);
            // info string
            NSMutableString *infoStr = [NSMutableString string];
            
            // searching finished torrents
            NSArray* seedTrs = trInfos.seedingTorrents;
            for ( NSNumber* trId in downIds )
            {
                int torrentId = [trId intValue];
                
                for( TRInfo* info in seedTrs )
                {
                    if( torrentId == info.trId )
                    {
                        // we have found torrent that is finished
                        [infoStr appendString: [NSString stringWithFormat:NSLocalizedString( @"Torrent: %@, has finished downloading\n", @""), info.name] ];
                    }
                }
            } // end for searching
            
            if( infoStr.length > 0 )
            {
                //NSLog(@"Found finished torrents: %@", infoStr);
                // we should show
                // show local notification
                UILocalNotification *notification = [[UILocalNotification alloc] init];
                
                /* supported only on iOS > 8.1
                notification.alertTitle = @"Torrent(s) downloaded";
                */
                
                notification.alertBody = infoStr;
                notification.soundName = UILocalNotificationDefaultSoundName;
                
                [[UIApplication sharedApplication] presentLocalNotificationNow:notification];
                
                [self finishBackgroundFetch:UIBackgroundFetchResultNewData];
            }
            else
            {
                //NSLog(@"No finished torrents found. Exit.");
                [self finishBackgroundFetch:UIBackgroundFetchResultNoData];
            }
        }
    }
}

- (void)application:(UIApplication *)application performFetchWithCompletionHandler:(void (^)(UIBackgroundFetchResult))completionHandler
{
    if (_backgroundFetchCompletion)
    {
        completionHandler(UIBackgroundFetchResultNoData);
        return;
    }

    // Fetch the latest torrent status from the configured server.
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSDictionary *plist = [defaults dictionaryForKey: USERDEFAULTS_BGFETCH_KEY_RPCCONFG];
    
    if( plist )
    {
        //NSLog(@"BackgroundFetch: - GETTING DATA .... ");
        
        RPCServerConfig *config = [[RPCServerConfig alloc] initFromPList:plist];
        // try to get update on this torrents
        
        // set request timeout max to 5 seconds
        config.requestTimeout = 5;
        RPCConnector *connector = [[RPCConnector alloc] initWithConfig:config andDelegate:self];
        _backgroundFetchCompletion = [completionHandler copy];
        // try to get all torrents
        [connector getAllTorrents];
    }
    else
    {
        //NSLog(@"BackgroundFetch: - NO DATA FETCHED");
        completionHandler(UIBackgroundFetchResultNoData);
    }
}


@end
