import '../models/caffeine_estimate_model.dart';

// Exposes caffeine totals and the bedtime estimate to the summary view.
class CaffeineEstimatePresenter {
  CaffeineEstimatePresenter(this._model);

  final CaffeineEstimateModel _model;

  int get totalIntakeMilligrams =>
      _model.logs.fold<int>(0, (total, log) => total + log.quantityMg);

  double? get estimatedRemainingMilligrams =>
      _model.estimatedRemainingMilligrams;

  double get halfLifeHours => CaffeineEstimateModel.averageAdultHalfLifeHours;
}
