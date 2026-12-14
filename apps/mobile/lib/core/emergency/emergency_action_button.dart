import 'package:flutter/material.dart';

import 'emergency_call_helper.dart';

/// App-bar action that asks for confirmation before dialing the emergency
/// number, so a stray tap cannot place a call.
class EmergencyActionButton extends StatelessWidget {
  const EmergencyActionButton({super.key, this.helper});

  final EmergencyCallHelper? helper;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.emergency),
      tooltip: 'Panggil darurat',
      onPressed: () => (helper ?? EmergencyCallHelper()).showAndCall(context),
    );
  }
}
