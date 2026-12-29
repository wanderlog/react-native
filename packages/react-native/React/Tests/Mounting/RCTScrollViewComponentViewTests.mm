/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * This source code is licensed under the MIT license found in the
 * LICENSE file in the root directory of this source tree.
 */

#import <React/RCTScrollViewComponentView.h>
#import <XCTest/XCTest.h>
#import <react/renderer/components/scrollview/ScrollViewProps.h>
#import <react/renderer/components/scrollview/ScrollViewShadowNode.h>
#import <react/renderer/components/view/ViewProps.h>
#import <react/renderer/components/view/ViewShadowNode.h>

using namespace facebook::react;

@interface RCTScrollViewComponentView (Tests)
- (void)_prepareForMaintainVisibleScrollPosition;
- (void)_adjustForMaintainVisibleContentPosition;
- (void)_remountChildren;
@end

@interface RCTScrollViewComponentViewTests : XCTestCase
@end

@implementation RCTScrollViewComponentViewTests

- (void)testMaintainVisibleContentPositionWithRemoveClippedSubviewsOutsideWindow
{
  // A list with both props that hasn't been shown yet, for example in an unselected tab. Its rows
  // have to be attached outside a window too, since the anchor is picked among the attached rows.
  RCTScrollViewComponentView *view = [[RCTScrollViewComponentView alloc] initWithFrame:CGRectMake(0, 0, 100, 400)];
  auto props = std::make_shared<ScrollViewProps>();
  props->maintainVisibleContentPosition = ScrollViewMaintainVisibleContentPosition{.minIndexForVisible = 0};
  props->removeClippedSubviews = true;
  [view updateProps:props oldProps:ScrollViewShadowNode::defaultSharedProps()];

  // ScrollView passes `removeClippedSubviews` to its content container too.
  RCTViewComponentView *contentView = [[RCTViewComponentView alloc] initWithFrame:CGRectMake(0, 0, 100, 2000)];
  auto contentProps = std::make_shared<ViewProps>();
  contentProps->removeClippedSubviews = true;
  [contentView updateProps:contentProps oldProps:ViewShadowNode::defaultSharedProps()];
  [view mountChildComponentView:contentView index:0];

  NSMutableArray<UIView *> *rows = [NSMutableArray new];
  for (NSInteger index = 0; index < 20; index++) {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, index * 100, 100, 100)];
    [contentView mountChildComponentView:(id)row index:index];
    [rows addObject:row];
  }
  view.scrollView.contentOffset = CGPointMake(0, 1000);
  [view _remountChildren];
  XCTAssertEqual(rows[10].superview, contentView);

  // Prepend three rows.
  [view _prepareForMaintainVisibleScrollPosition];
  for (UIView *row in rows) {
    row.frame = CGRectOffset(row.frame, 0, 300);
  }
  for (NSInteger index = 0; index < 3; index++) {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, index * 100, 100, 100)];
    [contentView mountChildComponentView:(id)row index:index];
  }
  [view _adjustForMaintainVisibleContentPosition];
  [view _remountChildren];

  XCTAssertEqual(view.scrollView.contentOffset.y, 1300);
}

- (void)testRemoveClippedSubviewsWithoutMaintainVisibleContentPositionSkipsWalkOutsideWindow
{
  // Without `maintainVisibleContentPosition`, rows mounted outside a window stay unattached until
  // the ScrollView is shown.
  RCTScrollViewComponentView *view = [[RCTScrollViewComponentView alloc] initWithFrame:CGRectMake(0, 0, 100, 400)];
  auto props = std::make_shared<ScrollViewProps>();
  props->removeClippedSubviews = true;
  [view updateProps:props oldProps:ScrollViewShadowNode::defaultSharedProps()];

  RCTViewComponentView *contentView = [[RCTViewComponentView alloc] initWithFrame:CGRectMake(0, 0, 100, 2000)];
  auto contentProps = std::make_shared<ViewProps>();
  contentProps->removeClippedSubviews = true;
  [contentView updateProps:contentProps oldProps:ViewShadowNode::defaultSharedProps()];
  [view mountChildComponentView:contentView index:0];

  UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  [contentView mountChildComponentView:(id)row index:0];
  [view _remountChildren];
  XCTAssertNil(row.superview);
}

@end
