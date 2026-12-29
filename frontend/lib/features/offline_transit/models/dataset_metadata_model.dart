class DatasetMetadataModel {
  const DatasetMetadataModel({
    required this.datasetId,
    required this.cityName,
    required this.country,
    required this.isDemo,
    required this.feedVersion,
    required this.feedStartDate,
    required this.feedEndDate,
    required this.importDate,
    required this.importStatus,
  });

  final String datasetId;
  final String cityName;
  final String country;
  final bool isDemo;
  final String feedVersion;
  final String feedStartDate;
  final String feedEndDate;
  final String importDate;
  final String importStatus;

  factory DatasetMetadataModel.fromMap(Map<String, Object?> map) {
    final isDefaultVal = map['is_default'] ?? map['is_demo'];
    return DatasetMetadataModel(
      datasetId: map['dataset_id']?.toString() ?? '',
      cityName: map['city_name']?.toString() ?? '',
      country: (map['country_name'] ?? map['country'])?.toString() ?? 'India',
      isDemo: (isDefaultVal as num?) == 1,
      feedVersion: map['feed_version']?.toString() ?? '',
      feedStartDate: map['feed_start_date']?.toString() ?? '',
      feedEndDate: map['feed_end_date']?.toString() ?? '',
      importDate: (map['imported_at'] ?? map['import_date'])?.toString() ?? '',
      importStatus: (map['status'] ?? map['import_status'])?.toString() ?? '',
    );
  }
}
