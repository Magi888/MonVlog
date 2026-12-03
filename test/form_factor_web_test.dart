import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:monvlog/app/form_factor.dart';

void main() {
  tearDown(() {
    FormFactor.debugPretendWeb = false;
  });

  testWidgets('phone viewport stays phone layout', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(390, 844)),
        child: SizedBox(),
      ),
    );
    final context = tester.element(find.byType(SizedBox));
    expect(FormFactor.isTvLayout(context), isFalse);
    expect(FormFactor.isPhoneLayout(context), isTrue);
    expect(FormFactor.isDesktopWeb(context), isFalse);
  });

  testWidgets('720p landscape uses TV shell without web flag', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(1280, 720)),
        child: SizedBox(),
      ),
    );
    final context = tester.element(find.byType(SizedBox));
    expect(FormFactor.isTvLayout(context), isTrue);
    expect(FormFactor.isDesktopWeb(context), isFalse);
  });

  testWidgets('desktop web threshold uses Netflix shell at 1024×640',
      (tester) async {
    FormFactor.debugPretendWeb = true;
    tester.view.physicalSize = const Size(1024, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(1024, 640)),
        child: SizedBox(),
      ),
    );
    final context = tester.element(find.byType(SizedBox));
    expect(FormFactor.isTvLayout(context), isTrue);
    expect(FormFactor.isDesktopWeb(context), isTrue);
  });

  testWidgets('without web flag, 1024×640 stays phone (native/tablet guard)',
      (tester) async {
    FormFactor.debugPretendWeb = false;
    tester.view.physicalSize = const Size(1024, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(1024, 640)),
        child: SizedBox(),
      ),
    );
    final context = tester.element(find.byType(SizedBox));
    expect(FormFactor.isTvLayout(context), isFalse);
    expect(FormFactor.isPhoneLayout(context), isTrue);
  });
}
