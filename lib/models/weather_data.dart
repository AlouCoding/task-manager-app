class WeatherData {
  final double temp;
  final String description;

  WeatherData({required this.temp, required this.description});

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    return WeatherData(
      temp: json['main']['temp'].toDouble(),
      description: json['weather'][0]['description'],
    );
  }
}