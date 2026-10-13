import 'package:cloud_firestore/cloud_firestore.dart';

class VastuPlanModel {

  final String id;
  final String userId;
  final double plotWidth;
  final double plotLength;
  final String facing;
  final Map layoutData;

  VastuPlanModel({
    required this.id,
    required this.userId,
    required this.plotWidth,
    required this.plotLength,
    required this.facing,
    required this.layoutData,
  });

  factory VastuPlanModel.fromFirestore(DocumentSnapshot doc) {

    Map data = doc.data() as Map;

    return VastuPlanModel(
      id: doc.id,
      userId: data['userId'],
      plotWidth: data['plotWidth'],
      plotLength: data['plotLength'],
      facing: data['facing'],
      layoutData: data['layoutData'],
    );
  }
}