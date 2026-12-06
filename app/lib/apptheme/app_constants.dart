// Grading API Token
import 'package:get/get.dart';
import 'package:logic_go_network/network/rest_client.dart';

const apiKey = String.fromEnvironment('XIMILAR_API_KEY');
const gradingUrl = "https://api.ximilar.com/card-grader/v2/grade";

// Price API Token
const priceApiKey = String.fromEnvironment('PRICECHARTING_API_KEY');

bool isPremium = true;

late RestClient restClient;
// const baseUrl = "http://139.59.36.221:8090/api/v1";
const baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://143.244.141.17:8090/api/v1');
String token = '';

String searchUrl(String query) => "https://www.pricecharting.com/api/products?t=$priceApiKey&q=$query";

String priceUrl(String id) => "https://www.pricecharting.com/api/product?t=$priceApiKey&id=$id";

bool isDarkMode() {
  return Get.context!.isDarkMode;
}
