//
//  CommonTableController.m
//  TransmissionRPCClient
//
//  Created by Alexey Chechetkin on 05.07.15.
//  Copyright (c) 2015 Alexey Chechetkin. All rights reserved.
//

#import "CommonTableController.h"
#import "GlobalConsts.h"

@implementation CommonTableController

{
    UILabel*    _errorLabel;
    UILabel*    _infoLabel;
    UILabel*    _footerLabel;
    UILabel*    _headerLabel;
    BOOL _usesDetailLayout;
    NSLayoutConstraint *_detailCardTop;
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];

    UISplitViewController *split = self.splitViewController;
    BOOL isDetailColumn = !split.isCollapsed && split.viewControllers.count > 1 &&
                          split.viewControllers.lastObject == self.navigationController;
    if (isDetailColumn != _usesDetailLayout)
    {
        _usesDetailLayout = isDetailColumn;
        [self updateTableBackground];
    }
    if (_detailCardTop)
    {
        CGFloat top = MAX(64.0, self.tableView.adjustedContentInset.top) + 16.0;
        if (_detailCardTop.constant != top)
            _detailCardTop.constant = top;
    }
}

- (void)updateTableBackground
{
    self.tableView.backgroundView = nil;
    _detailCardTop = nil;
    [_infoLabel removeFromSuperview];
    if (!_infoMessage)
        return;

    if (!_usesDetailLayout)
    {
        _infoLabel.translatesAutoresizingMaskIntoConstraints = YES;
        self.tableView.backgroundView = _infoLabel;
        return;
    }

    UIView *background = [[UIView alloc] initWithFrame:self.tableView.bounds];
    background.userInteractionEnabled = NO;

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    card.layer.cornerRadius = 12.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [background addSubview:card];

    _infoLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:_infoLabel];
    UILayoutGuide *safeArea = background.safeAreaLayoutGuide;
    _detailCardTop = [card.topAnchor constraintEqualToAnchor:background.topAnchor
                                                  constant:MAX(64.0, self.tableView.adjustedContentInset.top) + 16.0];
    NSLayoutConstraint *preferredWidth = [card.widthAnchor constraintEqualToAnchor:safeArea.widthAnchor constant:-40.0];
    preferredWidth.priority = UILayoutPriorityDefaultHigh;
    [NSLayoutConstraint activateConstraints:@[
        _detailCardTop,
        preferredWidth,
        [card.centerXAnchor constraintEqualToAnchor:safeArea.centerXAnchor],
        [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:safeArea.leadingAnchor constant:20.0],
        [card.widthAnchor constraintLessThanOrEqualToConstant:540.0],
        [_infoLabel.topAnchor constraintEqualToAnchor:card.topAnchor constant:20.0],
        [_infoLabel.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-20.0],
        [_infoLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:24.0],
        [_infoLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-24.0],
    ]];
    self.tableView.backgroundView = background;
}

/// set nil string to hide error message from top
- (void)setErrorMessage:(NSString *)errorMessage
{
    _errorMessage = errorMessage;
    
    // lazy instantiation
    if( !_errorLabel )
    {
        _errorLabel = [[UILabel  alloc] initWithFrame:CGRectZero];
        _errorLabel.backgroundColor = [UIColor errorColor];
        _errorLabel.textColor = [UIColor whiteColor];
        _errorLabel.numberOfLines = 0;
        _errorLabel.font = [UIFont systemFontOfSize:TABLEHEADER_ERRORLABEL_FONTSIZE];
        _errorLabel.textAlignment = NSTextAlignmentCenter;
    }

    if( errorMessage )
    {
        _errorLabel.text = errorMessage;
        [_errorLabel sizeToFit];
        
        CGRect r = self.tableView.bounds;
        r.size.height = _errorLabel.bounds.size.height + TABLEHEADER_ERRORLABEL_TOPBOTTOMMARGIN;
        
        _errorLabel.bounds = r;
        
        self.tableView.tableHeaderView = _errorLabel;
        [self.tableView scrollRectToVisible:CGRectMake(0, 0, 1, 1) animated:YES];
    }
    else if( self.tableView.tableHeaderView == _errorLabel )
    {
        self.tableView.tableHeaderView = nil;
    }
}

- (void)setInfoMessage:(NSString *)infoMessage
{
    BOOL hadMessage = _infoMessage != nil;
    _infoMessage = infoMessage;
    
    if( !_infoLabel )
    {
        _infoLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _infoLabel.textColor = UIColor.secondaryLabelColor;
        _infoLabel.font = [UIFont systemFontOfSize:TABLEVIEW_BACKGROUND_MESSAGE_FONTSIZE];
        _infoLabel.numberOfLines = 0;
        _infoLabel.textAlignment = NSTextAlignmentCenter;
    }
    
    _infoLabel.text = infoMessage;
    if (hadMessage != (infoMessage != nil))
        [self updateTableBackground];
}

- (void)setFooterInfoMessage:(NSString *)footerInfoMessage
{
    _footerInfoMessage = footerInfoMessage;
    
    if( !_footerLabel )
    {
        // show message at bottom
        _footerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _footerLabel.textAlignment = NSTextAlignmentCenter;
        _footerLabel.textColor = UIColor.secondaryLabelColor;
        _footerLabel.font = [UIFont systemFontOfSize:TABLEVIEW_FOOTER_MESSAGE_FONTSIZE];
        _footerLabel.numberOfLines = 0;
    }
    
    if( footerInfoMessage )
    {
        NSRange newLineRange = [footerInfoMessage rangeOfString:@"\n"];
        _footerLabel.numberOfLines = newLineRange.length == 0 ? 1 : 0;

        _footerLabel.text = footerInfoMessage;
        [_footerLabel sizeToFit];
        CGRect r = self.tableView.bounds;
        r.size.height = _footerLabel.bounds.size.height + TABLEVIEW_FOOTER_MESSAGE_TOPBOTTOM_MARGINGS;
        self.tableView.tableFooterView = _footerLabel;
    }
    else
        self.tableView.tableFooterView = nil;
}

- (void)setHeaderInfoMessage:(NSString *)headerInfoMessage
{
    _headerInfoMessage = headerInfoMessage;
    
    // show message at bottom
    if( !_headerLabel )
    {
        _headerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _headerLabel.textAlignment = NSTextAlignmentCenter;
        _headerLabel.textColor = UIColor.secondaryLabelColor;
        _headerLabel.font = [UIFont systemFontOfSize:TABLEVIEW_HEADER_MESSAGE_FONTSIZE];
        _headerLabel.numberOfLines = 0;
    }
    
    if( headerInfoMessage )
    {
        NSRange newLineRange = [headerInfoMessage rangeOfString:@"\n"];
        _headerLabel.numberOfLines = newLineRange.length == 0 ? 1 : 0;
        _headerLabel.text = headerInfoMessage;
        [_headerLabel sizeToFit];
        
        CGRect r = self.tableView.bounds;
        r.size.height = _headerLabel.bounds.size.height + 20;
        
        _headerLabel.bounds = r;
        self.tableView.tableHeaderView = _headerLabel;
    }
    else
        self.tableView.tableHeaderView = nil;
}


@end
