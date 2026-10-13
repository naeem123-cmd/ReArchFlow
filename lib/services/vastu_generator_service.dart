import '../models/room_model.dart';

class VastuGeneratorService {

  static List<RoomModel> generateLayout({

    required double plotWidth,
    required double plotHeight,

    required double frontSetback,
    required double backSetback,
    required double leftSetback,
    required double rightSetback,

    required String type,

  }) {

    double buildWidth =
        plotWidth - leftSetback - rightSetback;

    double buildHeight =
        plotHeight - frontSetback - backSetback;

    List<RoomModel> rooms = [];

    if (type == "1BHK") {

      rooms.add(
        RoomModel(
          name: "Living",
          x: leftSetback,
          y: frontSetback,
          width: buildWidth,
          height: buildHeight * 0.4,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Kitchen",
          x: leftSetback,
          y: frontSetback + buildHeight * 0.4,
          width: buildWidth * 0.4,
          height: buildHeight * 0.3,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Bedroom",
          x: leftSetback + buildWidth * 0.4,
          y: frontSetback + buildHeight * 0.4,
          width: buildWidth * 0.6,
          height: buildHeight * 0.3,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Bathroom",
          x: leftSetback,
          y: frontSetback + buildHeight * 0.7,
          width: buildWidth * 0.3,
          height: buildHeight * 0.3,
        ),
      );

    }

    if (type == "2BHK") {

      rooms.add(
        RoomModel(
          name: "Living",
          x: leftSetback,
          y: frontSetback,
          width: buildWidth,
          height: buildHeight * 0.35,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Kitchen",
          x: leftSetback,
          y: frontSetback + buildHeight * 0.35,
          width: buildWidth * 0.4,
          height: buildHeight * 0.3,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Bedroom 1",
          x: leftSetback + buildWidth * 0.4,
          y: frontSetback + buildHeight * 0.35,
          width: buildWidth * 0.6,
          height: buildHeight * 0.3,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Bedroom 2",
          x: leftSetback,
          y: frontSetback + buildHeight * 0.65,
          width: buildWidth * 0.6,
          height: buildHeight * 0.35,
        ),
      );

      rooms.add(
        RoomModel(
          name: "Bathroom",
          x: leftSetback + buildWidth * 0.6,
          y: frontSetback + buildHeight * 0.65,
          width: buildWidth * 0.4,
          height: buildHeight * 0.35,
        ),
      );

    }

    return rooms;
  }

}