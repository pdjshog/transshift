#import <UIKit/UIKit.h>
#import "GlobalConsts.h"
#import "RPCServerConfigDB.h"
#import "RPCConnector.h"
#import "ServerListController.h"
#import "ChooseServerToAddTorrentController.h"
#import "TorrentListController.h"
#import "InfoMessage.h"
#import "FSDirectory.h"
#import "MagnetURL.h"
#import "TorrentFile.h"

@interface SceneDelegate : UIResponder <UIWindowSceneDelegate, RPCConnectorDelegate>

@property (strong, nonatomic) UIWindow *window;

@end

@implementation SceneDelegate
{
    NSURL *_pendingURL;
    TorrentFile *_torrentFile;
    MagnetURL *_magnetURL;
    UINavigationController *_chooseNav;
    BOOL _isDismissingChooser;
    NSArray *_unwantedFilesIdx;
}

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions
{
    if (![scene isKindOfClass:[UIWindowScene class]])
        return;

    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];

    ServerListController *serverList = instantiateController( CONTROLLER_ID_SERVERLIST );

    UINavigationController *leftNav = [[UINavigationController alloc] initWithRootViewController:serverList];
    preferBigTitleForNavController(leftNav);

    UIViewController *rootController = leftNav;

    BOOL usesSplitView = self.window.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad;
#if TARGET_OS_MACCATALYST
    usesSplitView = YES;
#endif
    if (usesSplitView)
    {
        TorrentListController *trc = instantiateController( CONTROLLER_ID_TORRENTLIST );
        trc.infoMessage = NSLocalizedString(@"There is no selected server. Select server from list of servers.", @"");
        trc.title = NSLocalizedString(@"Transmission remote client", @"TorrentList start title");
        trc.popoverButtonTitle = NSLocalizedString(@"Servers", @"ServerListController title");

        UINavigationController *rightNav = [[UINavigationController alloc] initWithRootViewController:trc];
        trc.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;

        UISplitViewController *splitView = [[UISplitViewController alloc] init];
        splitView.viewControllers = @[ leftNav, rightNav ];
        splitView.primaryBackgroundStyle = UISplitViewControllerBackgroundStyleSidebar;
        splitView.preferredDisplayMode = UISplitViewControllerDisplayModeOneBesideSecondary;
        splitView.minimumPrimaryColumnWidth = 230.0;
        splitView.maximumPrimaryColumnWidth = 275.0;
        splitView.preferredPrimaryColumnWidthFraction = 0.28;
        splitView.delegate = trc;
        rootController = splitView;
    }

    self.window.rootViewController = rootController;

    self.window.backgroundColor = UIColor.systemBackgroundColor;
    [self.window makeKeyAndVisible];
    _pendingURL = connectionOptions.URLContexts.anyObject.URL;
}

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts
{
    _pendingURL = URLContexts.anyObject.URL;
    if (scene.activationState == UISceneActivationStateForegroundActive)
        [self openPendingURL];
}

- (void)sceneDidBecomeActive:(UIScene *)scene
{
    [self openPendingURL];
}

- (void)sceneWillResignActive:(UIScene *)scene
{
    [[RPCServerConfigDB sharedDB] saveDB];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (UIViewController *)presentationController
{
    UIViewController *controller = self.window.rootViewController;
    while (controller.presentedViewController && !controller.presentedViewController.isBeingDismissed)
        controller = controller.presentedViewController;
    return controller;
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"OK", @"")
                                             style:UIAlertActionStyleDefault handler:nil]];
    [[self presentationController] presentViewController:alert animated:YES completion:nil];
}

- (void)openPendingURL
{
    NSURL *url = _pendingURL;
    if (!url || _isDismissingChooser)
        return;

    if (_chooseNav.presentingViewController)
    {
        [self dismissChooserAnimated:NO];
        return;
    }
    _pendingURL = nil;

    _torrentFile = nil;
    _magnetURL = nil;

    if( [MagnetURL isMagnetURL:url] )
    {
        _magnetURL = [MagnetURL magnetWithURL:url];
    }
    else
    {
        BOOL accessingFile = [url startAccessingSecurityScopedResource];
        NSFileCoordinator *coordinator = [[NSFileCoordinator alloc] initWithFilePresenter:nil];
        [coordinator coordinateReadingItemAtURL:url options:NSFileCoordinatorReadingWithoutChanges error:nil
                                     byAccessor:^(NSURL *readableURL) {
            self->_torrentFile = [TorrentFile torrentFileWithURL:readableURL];
        }];
        if (accessingFile)
            [url stopAccessingSecurityScopedResource];
    }

    if( [RPCServerConfigDB sharedDB].db.count > 0 && ( _torrentFile || _magnetURL ) )
    {
        // presenting view controller to choose from several remote servers
        ChooseServerToAddTorrentController *chooseServerController = instantiateController( CONTROLLER_ID_CHOOSESERVER );

        chooseServerController.isMagnet = ( _magnetURL != nil );

        if( _magnetURL )
        {
            [chooseServerController setTorrentTitle:_magnetURL.name andTorrentSize:_magnetURL.torrentSizeString];
            chooseServerController.announceList = _magnetURL.trackerList;
        }
        else
        {
            [chooseServerController setTorrentTitle:_torrentFile.name andTorrentSize:_torrentFile.torrentSizeString];

            chooseServerController.files = _torrentFile.fileList;
            chooseServerController.announceList = _torrentFile.trackerList;
        }

        UIBarButtonItem *leftButton = [[UIBarButtonItem alloc] initWithTitle:NSLocalizedString(@"Cancel", @"")
                                                                       style:UIBarButtonItemStylePlain
                                                                      target:self
                                                                      action:@selector(dismissChooseServerController)];

        UIBarButtonItem *rightButton = [[UIBarButtonItem alloc] initWithTitle:NSLocalizedString(@"OK", @"")
                                                                        style:UIBarButtonItemStylePlain
                                                                       target:self
                                                                       action:@selector(addTorrentToSelectedServer)];

        if (@available(iOS 26.0, *))
        {
            rightButton.style = UIBarButtonItemStyleProminent;
            rightButton.tintColor = UIColor.systemBlueColor;
        }
        chooseServerController.navigationItem.leftBarButtonItem = leftButton;
        chooseServerController.navigationItem.rightBarButtonItem = rightButton;

        _chooseNav = [[UINavigationController alloc] initWithRootViewController:chooseServerController];
        _chooseNav.modalPresentationStyle = UIModalPresentationFormSheet;

        [[self presentationController] presentViewController:_chooseNav animated:YES completion:nil];
    }
    else
    {
        [self showAlertWithTitle:NSLocalizedString(@"There are no servers avalable", nil)
                         message:NSLocalizedString(@"Add server to the list and try again", nil)];
    }
}

- (void)addTorrentToServerWithRPCConfig:(RPCServerConfig*)config priority:(int)priority startNow:(BOOL)startNow
{
    RPCConnector *connector = [[RPCConnector alloc] initWithConfig:config andDelegate:self];

    if( _torrentFile )
    {
        if( _unwantedFilesIdx )
            [connector addTorrentWithData:_torrentFile.torrentData
                                 priority:priority
                         startImmidiately:startNow
                          indexesUnwanted:_unwantedFilesIdx];
        else
            [connector addTorrentWithData:_torrentFile.torrentData
                                 priority:priority
                         startImmidiately:startNow];
    }
    else if( _magnetURL )
    {
        [connector addTorrentWithMagnet:_magnetURL.urlString
                               priority:priority
                       startImmidiately:startNow];
    }
}

- (void)gotTorrentAdded
{
    InfoMessage *msg = [InfoMessage infoMessageWithSize:CGSizeMake(300, 50)];
    [msg showInfo:NSLocalizedString(@"New torrent has been added", @"AppDelegate float message")
         fromView:self.window.rootViewController.view];
}

- (void)addTorrentToSelectedServer
{
    ChooseServerToAddTorrentController *csc = (ChooseServerToAddTorrentController*)_chooseNav.viewControllers[0];

    _unwantedFilesIdx = nil;

    if( csc.files )
    {
        NSArray *tmp = csc.files.rootItem.rpcFileIndexesUnwanted;
        _unwantedFilesIdx = ( tmp && tmp.count > 0 ) ? tmp : nil;
    }

    [self addTorrentToServerWithRPCConfig:csc.rpcConfig priority:csc.bandwidthPriority startNow:csc.startImmidiately];

    [self dismissChooseServerController];
}

- (void)dismissChooseServerController
{
    [self dismissChooserAnimated:YES];
}

- (void)dismissChooserAnimated:(BOOL)animated
{
    _isDismissingChooser = YES;
    [_chooseNav dismissViewControllerAnimated:animated completion:^{
        self->_chooseNav = nil;
        self->_isDismissingChooser = NO;
        if (self.window.windowScene.activationState == UISceneActivationStateForegroundActive)
            [self openPendingURL];
    }];
}

- (void)connector:(RPCConnector *)connector complitedRequestName:(NSString *)requestName withError:(NSString *)errorMessage
{
    [self showAlertWithTitle:NSLocalizedString(@"Can't add torrent", @"Alert view title") message:errorMessage];
}

@end
