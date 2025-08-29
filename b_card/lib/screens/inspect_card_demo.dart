import 'package:b_card/common/color_styles.dart';
import 'package:b_card/components/card_input_formatter.dart';
import 'package:b_card/components/card_month_input_formatter.dart';
import 'package:b_card/components/special_fa_text.dart';
import 'package:b_card/components/special_text.dart';
import 'package:flutter/material.dart';
import 'package:flip_card/flip_card.dart';
import 'package:flip_card/flip_card_controller.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';

class DemoCardState extends StatefulWidget {
  const DemoCardState({super.key});

  @override
  State<DemoCardState> createState() => _DemoCardStateState();
}

class _DemoCardStateState extends State<DemoCardState> {
  late ColorStyle appColor;
  late TextEditingController cardNumberController;
  late TextEditingController cardHolderNameController;
  late TextEditingController cardExpiryDateController;
  late TextEditingController cardCvvController;
  late FlipCardController flipCardController;

  @override
  void initState() {
    super.initState();
    appColor = ColorStyle();
    cardNumberController = TextEditingController(text: "6219 8619");
    cardHolderNameController = TextEditingController(text: "Lawejli");
    cardExpiryDateController = TextEditingController(text: "xx xx");
    cardCvvController = TextEditingController(text: "xxx");
    flipCardController = FlipCardController();
  }

  @override
  void dispose() {
    cardNumberController.dispose();
    cardHolderNameController.dispose();
    cardExpiryDateController.dispose();
    cardCvvController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf5f5f8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFf5f5f8),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black54,
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        title: const Text(
          'Card Demo',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Gap(20),
              SizedBox(
                height: 1050 / 3,
                width: 600 / 2.60,
                child: FlipCard(
                  controller: flipCardController,
                  fill: Fill.fillFront,
                  direction: FlipDirection.HORIZONTAL,
                  front: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(350 / 20),
                      color: appColor.appColor.fronBackgroundColor,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 10,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        // Fixed container for top image with consistent sizing
                        Container(
                          height: 60,
                          width: 80, // Added consistent width
                          alignment: Alignment.center,
                          child: Image.asset(
                            'assets/images/WhiteIcon.png',
                            height: 60,
                            width: 80,
                            fit: BoxFit.contain, // Ensures image fits within bounds
                          ),
                        ),
                        const Gap(5),
                       
                        const Gap(5),
                        // Fixed container for bottom logo with consistent positioning
                        Container(
                          width: double.infinity,
                          alignment: Alignment.bottomLeft,
                          padding: const EdgeInsets.only(left: 20),
                          child: Container(
                            height: 200,
                            width: 200, // Added consistent width for logo
                            alignment: Alignment.centerLeft,
                            child: Image.asset(
                              'assets/images/WhiteLogo.png',
                              height: 200,
                              width: 200,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  back: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(350 / 20),
                      color: appColor.appColor.backBackgroundColor,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    width: double.infinity,
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Column(
                            children: [
                              const Gap(10),
                              RotatedBox(
                                quarterTurns: 3,
                                child: SpecialText("SmartProfileBuilder.com",
                                    size: 10,
                                    color: appColor.appColor.backTextColor),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          color: Colors.black,
                          height: 1050 / 3,
                          width: 45,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Gap(40),
                              SpecialFaText(
                                  cardHolderNameController.text
                                      .replaceAll(" ", "\n"),
                                  size: 18,
                                  fontWeight: FontWeight.w500,
                                  color: appColor.appColor.backTextColor),
                              const Gap(10),
                              SpecialText(
                                  cardNumberController.text
                                      .replaceAll(" ", "\n")
                                      .toString(),
                                  size: 18,
                                  color: appColor.appColor.backTextColor),
                              const Gap(30),
                              Row(
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SpecialText('EXP',
                                          size: 12,
                                          color:
                                              appColor.appColor.backTextColor),
                                      SpecialText(cardExpiryDateController.text,
                                          size: 14,
                                          color:
                                              appColor.appColor.backTextColor),
                                    ],
                                  ),
                                  const Gap(20),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SpecialText('CVV2',
                                          size: 12,
                                          color:
                                              appColor.appColor.backTextColor),
                                      SpecialText(cardCvvController.text,
                                          size: 14,
                                          color:
                                              appColor.appColor.backTextColor),
                                    ],
                                  ),
                                ],
                              ),
                        
                              // Fixed container for Saman Bank logo with consistent sizing
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Gap(4),
                                  // Fixed container for bank logo
                                  Container(
                                    height: 130,
                                    width: 120, // Added consistent width
                                    alignment: Alignment.center,
                                    child: Image.asset(
                                      'assets/images/BlackLogo.png',
                                      height: 130,
                                      width: 120,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Gap(40),
              Column(
                children: [
                  SizedBox(
                    height: 20,
                    width: 180,
                    child: ListView.builder(
                      itemCount: appColor.colorList.length,
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(left: 5),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              appColor.appColor = appColor.colorList[index];
                              appColor.selectedIndex = index;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                                boxShadow: [
                                  if (appColor.selectedIndex == index)
                                    const BoxShadow(
                                      color: Colors.black,
                                      blurRadius: 5,
                                    ),
                                ],
                                border: appColor.selectedIndex == index
                                    ? Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      )
                                    : null,
                                borderRadius: BorderRadius.circular(99),
                                color: appColor
                                    .colorList[index].fronBackgroundColor),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}