import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../widgets/widgets.dart';

/// 02 Welcome. First start only.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Section.today.main,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(kPagePadding),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Spacer(),
            const EmptyStateTiger(),
            const SizedBox(height: 24),
            const AppText('Welcome to Takzo', size: 34, weight: FontWeight.w700, color: Colors.white),
            const AppText('ট্যাকজোতে স্বাগতম', size: TextSizes.sectionTitle, color: kYellow),
            const SizedBox(height: 16),
            const AppText(
              'See where your money goes, and how many days until you can buy something. Everything stays on this phone.',
              size: TextSizes.body,
              color: Colors.white,
              maxLines: 5,
            ),
            const Spacer(),
            Material(
              color: kYellow,
              borderRadius: BorderRadius.circular(kRadiusButton),
              child: InkWell(
                borderRadius: BorderRadius.circular(kRadiusButton),
                onTap: () => context.go('/choose-accounts?onboarding=1'),
                child: Container(
                  height: kPrimaryButtonHeight,
                  alignment: Alignment.center,
                  child: const AppText('Start', size: TextSizes.body, weight: FontWeight.w700, color: kInk),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
