// To parse this JSON data, do
//
//     final tripIdxPostRequest = tripIdxPostRequestFromJson(jsonString);

import 'dart:convert';

TripIdxPostRequest tripIdxPostRequestFromJson(String str) =>
    TripIdxPostRequest.fromJson(json.decode(str));

String tripIdxPostRequestToJson(TripIdxPostRequest data) =>
    json.encode(data.toJson());

class TripIdxPostRequest {
  String fullname;
  String phone;
  String email;
  String image;
  String password;

  TripIdxPostRequest({
    required this.fullname,
    required this.phone,
    required this.email,
    required this.image,
    required this.password,
  });

  factory TripIdxPostRequest.fromJson(Map<String, dynamic> json) =>
      TripIdxPostRequest(
        fullname: json["fullname"],
        phone: json["phone"],
        email: json["email"],
        image: json["image"],
        password: json["password"],
      );

  Map<String, dynamic> toJson() => {
    "fullname": fullname,
    "phone": phone,
    "email": email,
    "image": image,
    "password": password,
  };
}
