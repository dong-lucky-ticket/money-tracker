// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seven_digits_draw.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SevenDigitsDrawAdapter extends TypeAdapter<SevenDigitsDraw> {
  @override
  final int typeId = 13;

  @override
  SevenDigitsDraw read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SevenDigitsDraw(
      issue: fields[0] as String,
      publishDate: fields[1] as DateTime,
      numbers: (fields[2] as List).cast<String>(),
      announcementUrl: fields[3] as String,
      prizeTiers: (fields[4] as List).cast<SevenDigitsPrizeTier>(),
      salesAmount: fields[5] as String?,
      poolAmount: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, SevenDigitsDraw obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.issue)
      ..writeByte(1)
      ..write(obj.publishDate)
      ..writeByte(2)
      ..write(obj.numbers)
      ..writeByte(3)
      ..write(obj.announcementUrl)
      ..writeByte(4)
      ..write(obj.prizeTiers)
      ..writeByte(5)
      ..write(obj.salesAmount)
      ..writeByte(6)
      ..write(obj.poolAmount);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SevenDigitsDrawAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SevenDigitsPrizeTierAdapter extends TypeAdapter<SevenDigitsPrizeTier> {
  @override
  final int typeId = 14;

  @override
  SevenDigitsPrizeTier read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SevenDigitsPrizeTier(
      level: fields[0] as String,
      winnerCount: fields[1] as String,
      singlePrize: fields[2] as String,
    );
  }

  @override
  void write(BinaryWriter writer, SevenDigitsPrizeTier obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.level)
      ..writeByte(1)
      ..write(obj.winnerCount)
      ..writeByte(2)
      ..write(obj.singlePrize);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SevenDigitsPrizeTierAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
