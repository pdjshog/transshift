//
//  ServerListItemCell.m
//  TransmissionRPCClient
//
//  Created by Alexey Chechetkin on 24.06.15.
//  Copyright (c) 2015 Alexey Chechetkin. All rights reserved.
//

#import "ServerListItemCell.h"

@implementation ServerListItemCell

{
    UISegmentedControl *_segmentButton;
    __weak IBOutlet NSLayoutConstraint *_labelNameTrailConstraint;
    __weak IBOutlet UIImageView *_serverIcon;
}

// add Edit button to the row
- (void)awakeFromNib
{
    [super awakeFromNib];
    UIImageSymbolConfiguration *symbol = [UIImageSymbolConfiguration configurationWithPointSize:14.0
                                                                                         weight:UIImageSymbolWeightSemibold];
    _serverIcon.image = [UIImage systemImageNamed:@"externaldrive" withConfiguration:symbol];
    _serverIcon.tintColor = UIColor.systemBlueColor;
    _serverIcon.backgroundColor = [UIColor.systemBlueColor colorWithAlphaComponent:0.14];
    _serverIcon.layer.cornerRadius = 7.0;
    _serverIcon.layer.cornerCurve = kCACornerCurveContinuous;

   // lets try uisegmented control
    _segmentButton = [[UISegmentedControl alloc] initWithItems:@[ NSLocalizedString(@"Edit", @"") ]];
    [_segmentButton setTintColor:[UIColor grayColor]];
    [_segmentButton addTarget:self action:@selector(segmentTouched:) forControlEvents:UIControlEventValueChanged];
    [_segmentButton setWidth:_segmentButton.bounds.size.width * 1.5 forSegmentAtIndex:0];
    
    self.editingAccessoryView = _segmentButton;
}

- (void)segmentTouched:(UISegmentedControl*)sender
{
    //sender.selectedSegmentIndex = UISegmentedControlNoSegment;
    if( self.delegate && [self.delegate respondsToSelector:@selector(editButtonTouched:atPath:)] )
        [self.delegate editButtonTouched:sender atPath:self.indexPath];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        sender.selectedSegmentIndex = UISegmentedControlNoSegment;
    });
}

- (void)willTransitionToState:(UITableViewCellStateMask)state
{
    if( state == (UITableViewCellStateShowingEditControlMask | UITableViewCellStateShowingDeleteConfirmationMask) )
        _labelNameTrailConstraint.constant = -(16 + _segmentButton.bounds.size.width);
    else
        _labelNameTrailConstraint.constant = - 8;
    
    [super willTransitionToState:state];
}

@end
