import 'package:flutter/material.dart';

abstract final class AppConstants {
  static const String parameterGlucose = 'Glucose';
  static const String parameterProtein = 'Protein';
  static const String parameterSalinity = 'Salinity';

  static const List<String> parameterOptions = [
    parameterGlucose,
    parameterProtein,
    parameterSalinity,
  ];

  static const String statusNormal = 'Normal';
  static const String statusHipoproteinemia = 'Hipoproteinemia';
  static const String statusHiperproteinemia = 'Hiperproteinemia';
  static const String statusHipoglikemi = 'Hipoglikemi';
  static const String statusPrediabetes = 'Prediabetes';
  static const String statusDiabetes = 'Diabetes';
  static const String statusHiponatremi = 'Hiponatremi';
  static const String statusHipernatremi = 'Hipernatremi';

  static const Color clinicalBackground = Color(0xFFF5F7FA);
  static const Color clinicalSurface = Color(0xFFFFFFFF);
  static const Color clinicalBorder = Color(0xFFE2E8F0);
  static const Color clinicalPrimary = Color(0xFF1E3A5F);
  static const Color statusNormalGreen = Color(0xFF2E7D32);
  static const Color statusWarningOrange = Color(0xFFEF6C00);
  static const Color statusCautionYellow = Color(0xFFF9A825);
  static const Color statusDangerRed = Color(0xFFC62828);

  static String unitForParameter(String parameterType) {
    switch (parameterType) {
      case parameterProtein:
        return 'g/dL';
      case parameterGlucose:
        return 'mg/dL';
      case parameterSalinity:
        return 'mEq/L';
      default:
        return '';
    }
  }

  static String categorizeValue(String parameterType, double value) {
    switch (parameterType) {
      case parameterProtein:
        return _categorizeProtein(value);
      case parameterGlucose:
        return _categorizeGlucose(value);
      case parameterSalinity:
        return _categorizeSalinity(value);
      default:
        return statusNormal;
    }
  }

  static Color statusBackgroundColor(String categoryStatus) {
    switch (categoryStatus) {
      case statusNormal:
        return statusNormalGreen;
      case statusHipoproteinemia:
      case statusHipoglikemi:
      case statusHiponatremi:
        return statusWarningOrange;
      case statusPrediabetes:
        return statusCautionYellow;
      case statusDiabetes:
      case statusHiperproteinemia:
      case statusHipernatremi:
        return statusDangerRed;
      default:
        return clinicalBorder;
    }
  }

  static Color statusForegroundOnBadge(String categoryStatus) {
    if (categoryStatus == statusPrediabetes) {
      return const Color(0xFF3E2723);
    }
    if (categoryStatus == statusNormal) {
      return Colors.white;
    }
    return Colors.white;
  }
}

String _categorizeProtein(double valueGPerDl) {
  if (valueGPerDl < 6.0) {
    return AppConstants.statusHipoproteinemia;
  }
  if (valueGPerDl <= 8.3) {
    return AppConstants.statusNormal;
  }
  return AppConstants.statusHiperproteinemia;
}

String _categorizeGlucose(double valueMgPerDl) {
  if (valueMgPerDl < 70) {
    return AppConstants.statusHipoglikemi;
  }
  if (valueMgPerDl <= 99) {
    return AppConstants.statusNormal;
  }
  if (valueMgPerDl <= 125) {
    return AppConstants.statusPrediabetes;
  }
  return AppConstants.statusDiabetes;
}

String _categorizeSalinity(double valueMEqPerL) {
  if (valueMEqPerL < 135) {
    return AppConstants.statusHiponatremi;
  }
  if (valueMEqPerL <= 145) {
    return AppConstants.statusNormal;
  }
  return AppConstants.statusHipernatremi;
}
