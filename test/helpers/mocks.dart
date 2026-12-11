import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

/// A successful Dio response carrying [data].
Response<dynamic> dioResponse(Object? data, {int statusCode = 200}) =>
    Response<dynamic>(
      requestOptions: RequestOptions(),
      data: data,
      statusCode: statusCode,
    );
