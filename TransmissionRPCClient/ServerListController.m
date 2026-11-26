//
//  ServerListController.m
//  TransmissionRPCClient
//
//  Created by Alexey Chechetkin on 24.06.15.
//  Copyright (c) 2015 Alexey Chechetkin. All rights reserved.
//

#import "ServerListController.h"
#import "ServerListItemCell.h"
#import "RPCServerConfigController.h"
#import "TorrentListController.h"
#import "StatusListController.h"
#import "RPCServerConfigDB.h"
#import "GlobalConsts.h"

@interface ServerListController () <ServerListItemCellDelegate>

@property (strong, nonatomic) RPCServerConfigController *rpcConfigController;

@end

@implementation ServerListController

{
    UIBarButtonItem *_buttonDone;
    UIBarButtonItem *_buttonEdit;
    UIBarButtonItem *_buttonAdd;
    
    StatusListController *_statusListController;
    UIView *_sidebarEmptyHeader;
    CGFloat _sidebarEmptyHeaderWidth;
    UIContentSizeCategory _sidebarEmptyHeaderContentSize;
    
    NSString        *_version;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    self.title = SERVERLIST_CONTROLLER_TITLE;
       
     // predefine buttons
    _buttonDone = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                target:self
                                                                action:@selector(toggleEditMode)];
    
    _buttonEdit = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"pencil"]
                                                style:UIBarButtonItemStylePlain
                                               target:self
                                               action:@selector(toggleEditMode)];
    _buttonEdit.accessibilityLabel = NSLocalizedString(@"Edit servers", @"Server list action");
    
    _buttonAdd = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
                                                               target:self
                                                               action:@selector(showAddNewRPCConfigController)];
    
    self.navigationItem.leftBarButtonItem = _buttonEdit;
    self.navigationItem.rightBarButtonItem = _buttonAdd;
    
    // show version
    _version = [NSString stringWithFormat: NSLocalizedString(@"version %@(%@)", "ServerListController version"),
                         [NSBundle mainBundle].infoDictionary[@"CFBundleShortVersionString"],
                         [NSBundle mainBundle].infoDictionary[@"CFBundleVersion"]];
    
    //self.footerInfoMessage = _version;
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];

    if (!self.splitViewController)
        return;

    if ([RPCServerConfigDB sharedDB].db.count > 0)
    {
        if (_sidebarEmptyHeader && self.tableView.tableHeaderView == _sidebarEmptyHeader)
            self.tableView.tableHeaderView = nil;
        return;
    }

    if (!_sidebarEmptyHeader)
    {
        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"externaldrive"
                                                                     withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:22.0
                                                                                                                     weight:UIImageSymbolWeightMedium]]];
        icon.tintColor = UIColor.secondaryLabelColor;
        icon.contentMode = UIViewContentModeCenter;

        UILabel *message = [[UILabel alloc] init];
        message.text = NSLocalizedString(@"There are no servers available add server to the list", nil);
        message.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
        message.adjustsFontForContentSizeCategory = YES;
        message.textColor = UIColor.secondaryLabelColor;
        message.textAlignment = NSTextAlignmentCenter;
        message.numberOfLines = 0;

        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[icon, message]];
        stack.axis = UILayoutConstraintAxisVertical;
        stack.spacing = 8.0;
        stack.layoutMargins = UIEdgeInsetsMake(16.0, 10.0, 16.0, 10.0);
        stack.layoutMarginsRelativeArrangement = YES;
        stack.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
        stack.layer.cornerRadius = 10.0;
        stack.layer.cornerCurve = kCACornerCurveContinuous;
        stack.translatesAutoresizingMaskIntoConstraints = NO;

        _sidebarEmptyHeader = [[UIView alloc] init];
        [_sidebarEmptyHeader addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[
            [stack.leadingAnchor constraintEqualToAnchor:_sidebarEmptyHeader.leadingAnchor constant:14.0],
            [stack.trailingAnchor constraintEqualToAnchor:_sidebarEmptyHeader.trailingAnchor constant:-14.0],
            [stack.topAnchor constraintEqualToAnchor:_sidebarEmptyHeader.topAnchor constant:10.0],
            [stack.bottomAnchor constraintEqualToAnchor:_sidebarEmptyHeader.bottomAnchor],
        ]];
    }

    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    UIContentSizeCategory contentSize = self.traitCollection.preferredContentSizeCategory;
    BOOL headerIsAttached = self.tableView.tableHeaderView == _sidebarEmptyHeader;
    if (headerIsAttached && fabs(width - _sidebarEmptyHeaderWidth) < 0.5 &&
        [contentSize isEqualToString:_sidebarEmptyHeaderContentSize])
        return;

    _sidebarEmptyHeaderWidth = width;
    _sidebarEmptyHeaderContentSize = contentSize;
    CGSize size = [_sidebarEmptyHeader systemLayoutSizeFittingSize:CGSizeMake(width, 0.0)
                                    withHorizontalFittingPriority:UILayoutPriorityRequired
                                          verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    CGFloat height = ceil(size.height);
    if (!headerIsAttached || CGRectGetHeight(_sidebarEmptyHeader.frame) != height)
    {
        // UITableView owns the header's position and width while it is attached.
        CGRect frame = _sidebarEmptyHeader.frame;
        frame.size = CGSizeMake(width, height);
        _sidebarEmptyHeader.frame = frame;
        self.tableView.tableHeaderView = _sidebarEmptyHeader;
    }
}

- (void)viewDidAppear:(BOOL)animated
{
    [super viewDidAppear:animated];
    
    [_statusListController stopUpdating];
    _statusListController = nil;

    // fixing left button title for popOver navigation bar
    if( self.splitViewController && self.splitViewController.viewControllers.count > 1)
    {
        UINavigationController *nav = self.splitViewController.viewControllers[1];
        TorrentListController *tlc = nav.viewControllers[0];
        
        tlc.items = nil;
        tlc.infoMessage = NSLocalizedString( @"There is no selected server.", @"" );
        tlc.errorMessage = nil;
        tlc.footerInfoMessage = nil;
        tlc.popoverButtonTitle = SERVERLIST_CONTROLLER_TITLE;
        
        [nav popToRootViewControllerAnimated:YES];
    }
    
    // - BACKGOUND FETCHING remove keys for background fetching
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults removeObjectForKey:USERDEFAULTS_BGFETCH_KEY_RPCCONFG];
    [defaults removeObjectForKey:USERDEFAULTS_BGFETCH_KEY_DOWNTORRENTIDS];
    // ---
}

- (void)toggleEditMode
{
    BOOL editing = !self.tableView.editing;
    [self.tableView setEditing:editing animated:YES];
    self.navigationItem.leftBarButtonItem = editing ? _buttonDone : _buttonEdit;
}

- (void)showAddNewRPCConfigController
{
    [self showRPCConfigControllerForConfig:nil];
}

- (void)showRPCConfigControllerForConfig:(RPCServerConfig *)config
{
    if (self.rpcConfigController &&
        self.rpcConfigController.navigationController.topViewController == self.rpcConfigController)
        return;

    UISplitViewController *split = self.splitViewController;
    UINavigationController *navigation = self.navigationController;
    if (!split.isCollapsed && split.viewControllers.count > 1 &&
        [split.viewControllers.lastObject isKindOfClass:[UINavigationController class]])
    {
        navigation = (UINavigationController *)split.viewControllers.lastObject;
    }

    RPCServerConfigController *form = instantiateController(CONTROLLER_ID_RPCSERVERCONFIG);
    form.config = config;
    form.title = config ? NSLocalizedString(@"Edit server", @"RPCConfigController title")
                        : NSLocalizedString(@"Add new server", @"");
    form.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    form.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                          target:self
                                                                                          action:@selector(cancelRPCConfig)];
    NSString *saveTitle = config ? NSLocalizedString(@"Save", @"") : NSLocalizedString(@"Add", @"");
    UIBarButtonItem *save = [[UIBarButtonItem alloc] initWithTitle:saveTitle style:UIBarButtonItemStyleDone
                                                           target:self action:@selector(saveRPCConfig)];
    if (@available(iOS 26.0, *))
    {
        save.style = UIBarButtonItemStyleProminent;
        save.tintColor = UIColor.systemBlueColor;
    }
    form.navigationItem.rightBarButtonItem = save;

    self.rpcConfigController = form;
    [navigation pushViewController:form animated:YES];
}

- (void)closeRPCConfigAnimated:(BOOL)animated
{
    RPCServerConfigController *form = self.rpcConfigController;
    self.rpcConfigController = nil;
    UINavigationController *navigation = form.navigationController;
    if (form && navigation.topViewController == form)
        [navigation popViewControllerAnimated:animated];
}

- (void)cancelRPCConfig
{
    [self closeRPCConfigAnimated:YES];
}

- (void)saveRPCConfig
{
    RPCServerConfigController *form = self.rpcConfigController;
    if (![form saveConfig])
        return;

    NSMutableArray *servers = [RPCServerConfigDB sharedDB].db;
    if (![servers containsObject:form.config])
        [servers addObject:form.config];
    [[RPCServerConfigDB sharedDB] saveDB];
    [self.tableView reloadData];
    [self closeRPCConfigAnimated:YES];
}

- (void)editButtonTouched:(UISegmentedControl *)button atPath:(NSIndexPath *)indexPath
{
    RPCServerConfig *config = [RPCServerConfigDB sharedDB].db[indexPath.row];
    if (self.tableView.isEditing)
        [self toggleEditMode];
    [self showRPCConfigControllerForConfig:config];
}

#pragma mark - TableView delegate methods

// handler for selecting server with config
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [self closeRPCConfigAnimated:NO];
    _statusListController = instantiateController(CONTROLLER_ID_TORRENTSSTATUSLIST);
    
    RPCServerConfig *selectedConfig = [RPCServerConfigDB sharedDB].db[indexPath.row];
    
    // - BACKGROUND FETCHING register config for background fetchig
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:selectedConfig.plist forKey:USERDEFAULTS_BGFETCH_KEY_RPCCONFG];
    // -
    
    _statusListController.config = selectedConfig ;
    _statusListController.title = selectedConfig.name;
    
    [self.navigationController pushViewController:_statusListController animated:YES];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    ServerListItemCell *cell = [tableView dequeueReusableCellWithIdentifier:CELL_ID_SERVERITEM forIndexPath:indexPath];
    RPCServerConfig *config = [RPCServerConfigDB sharedDB].db[indexPath.row];
    
    cell.nameLabel.text = config.name;
    cell.addressLabel.text = config.urlString;
    cell.indexPath = indexPath;
    cell.delegate = self;
    
    return cell;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
    NSUInteger itemsCount = [RPCServerConfigDB sharedDB].db.count;

    self.navigationItem.leftBarButtonItem.enabled = itemsCount > 0;
    self.infoMessage = itemsCount > 0 || self.splitViewController
        ? nil
        : NSLocalizedString(@"There are no servers available add server to the list", nil);
    
    return itemsCount > 0 ? 1 : 0;
 }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    return self.splitViewController ? nil : NSLocalizedString(@"List of configured servers", @"section title");
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath
{
    if( editingStyle == UITableViewCellEditingStyleDelete )
    {
        // perform delete of the item
        NSMutableArray *servers = [RPCServerConfigDB sharedDB].db;
        if (servers[indexPath.row] == self.rpcConfigController.config)
            [self closeRPCConfigAnimated:NO];
        [servers removeObjectAtIndex:indexPath.row];
        [[RPCServerConfigDB sharedDB] saveDB];
        
        NSUInteger count = [RPCServerConfigDB sharedDB].db.count;
        
        [tableView beginUpdates];
        
        if( count > 0 )
            [tableView deleteRowsAtIndexPaths:@[ indexPath ]
                             withRowAnimation:UITableViewRowAnimationAutomatic];
        else
            [tableView deleteSections:[NSIndexSet indexSetWithIndex:0]
                     withRowAnimation:UITableViewRowAnimationAutomatic];
        
        [tableView endUpdates];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return [RPCServerConfigDB sharedDB].db.count;
}


@end

