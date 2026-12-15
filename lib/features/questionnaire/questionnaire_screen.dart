import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/questionnaire_storage.dart';

class QuestionnaireScreen extends StatefulWidget {
  const QuestionnaireScreen({super.key});

  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  int _currentQuestion = 0;
  bool _isSaving = false;

  String? _skinType;
  String? _sensitivity;
  String? _budget;
  String? _outdoorExposure;
  String? _sunscreenOutdoorUse;

  final Set<String> _selectedConcerns = {};
  final Set<String> _selectedCategories = {};

  final Map<String, String?> _skincareRoutine = {
    'Cleanser': null,
    'Moisturiser': null,
    'Sunscreen': null,
  };

  final List<String> _skinTypes = [
    'Oily',
    'Dry',
    'Combination',
    'Normal',
    'Not sure',
  ];

  final List<String> _skinConcerns = [
    'Acne',
    'Redness',
    'Pigmentation',
    'Visible pores',
    'Blackheads',
    'Uneven skin appearance',
    'Oiliness / shine',
    'Dry-looking areas',
    'No particular concern',
  ];

  final List<String> _sensitivityOptions = [
    'Often',
    'Sometimes',
    'Rarely',
    'Never',
    'Not sure',
  ];

  final List<String> _routineOptions = ['Yes', 'No', 'Not sure'];

  final List<String> _productCategories = [
    'Cleanser',
    'Moisturiser',
    'Sunscreen',
    'Serum',
    'Toner',
    'Other',
  ];

  final List<String> _budgetOptions = [
    'Below RM30',
    'RM30 - RM60',
    'RM61 - RM100',
    'Above RM100',
    'Not sure',
  ];

  final List<String> _outdoorOptions = [
    'Rarely',
    'Sometimes',
    'Often',
    'Not sure',
  ];

  final List<String> _sunscreenOptions = [
    'Always',
    'Sometimes',
    'Rarely',
    'Never',
    'Not sure',
  ];

  final List<String> _questionTitles = [
    'Your Skin Type',
    'Your Skin Concerns',
    'Skin Sensitivity',
    'Current Skincare Routine',
    'Product Preferences',
    'Lifestyle & Habits',
  ];

  bool _isQuestionValid() {
    switch (_currentQuestion) {
      case 0:
        return _skinType != null;
      case 1:
        return _selectedConcerns.isNotEmpty;
      case 2:
        return _sensitivity != null;
      case 3:
        return _skincareRoutine.values.every((value) => value != null);
      case 4:
        return _selectedCategories.isNotEmpty && _budget != null;
      case 5:
        return _outdoorExposure != null && _sunscreenOutdoorUse != null;
      default:
        return false;
    }
  }

  void _nextQuestion() {
    if (!_isQuestionValid()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please answer all required questions.')),
      );
      return;
    }

    if (_currentQuestion < 5) {
      setState(() {
        _currentQuestion++;
      });
    } else {
      _saveQuestionnaire();
    }
  }

  void _previousQuestion() {
    if (_currentQuestion > 0) {
      setState(() {
        _currentQuestion--;
      });
    }
  }

  Future<void> _saveQuestionnaire() async {
    setState(() {
      _isSaving = true;
    });

    final answers = <String, dynamic>{
      'skinType': _skinType,
      'skinConcerns': _selectedConcerns.toList(),
      'sensitivity': _sensitivity,
      'skincareRoutine': _skincareRoutine,
      'productCategories': _selectedCategories.toList(),
      'budget': _budget,
      'outdoorExposure': _outdoorExposure,
      'sunscreenOutdoorUse': _sunscreenOutdoorUse,
    };

    try {
      await QuestionnaireStorage.saveAnswers(answers);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save your answers. Please try again.'),
        ),
      );
    }
  }

  Widget _buildHeader(String title, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: AppTheme.darkText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSingleChoice(
    List<String> options,
    String? selectedValue,
    ValueChanged<String> onSelected,
  ) {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      children: options.map((option) {
        final selected = selectedValue == option;

        return ChoiceChip(
          label: Text(option),
          selected: selected,
          onSelected: (_) => onSelected(option),
          selectedColor: AppTheme.primaryPurple,
          backgroundColor: Colors.white,
          side: BorderSide(
            color: selected ? AppTheme.primaryPurple : Colors.black12,
          ),
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppTheme.darkText,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
          showCheckmark: false,
        );
      }).toList(),
    );
  }

  Widget _buildMultipleChoice(
    List<String> options,
    Set<String> selectedValues,
    ValueChanged<String> onChanged,
  ) {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      children: options.map((option) {
        final selected = selectedValues.contains(option);

        return FilterChip(
          label: Text(option),
          selected: selected,
          onSelected: (_) => onChanged(option),
          selectedColor: AppTheme.lavenderBackground,
          backgroundColor: Colors.white,
          side: BorderSide(
            color: selected ? AppTheme.primaryPurple : Colors.black12,
          ),
          checkmarkColor: AppTheme.primaryPurple,
          labelStyle: TextStyle(
            color: selected ? AppTheme.primaryPurple : AppTheme.darkText,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRoutineQuestion(String product) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Do you currently use $product?',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 14),
          _buildSingleChoice(_routineOptions, _skincareRoutine[product], (
            value,
          ) {
            setState(() {
              _skincareRoutine[product] = value;
            });
          }),
        ],
      ),
    );
  }

  Widget _buildQuestionContent() {
    switch (_currentQuestion) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'What is your skin type?',
              'Choose the option that best describes your skin.',
            ),
            _buildSingleChoice(_skinTypes, _skinType, (value) {
              setState(() {
                _skinType = value;
              });
            }),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'What are your skin concerns?',
              'Select all concerns that you would like to focus on.',
            ),
            _buildMultipleChoice(_skinConcerns, _selectedConcerns, (value) {
              setState(() {
                if (value == 'No particular concern') {
                  _selectedConcerns.clear();

                  if (!_selectedConcerns.contains(value)) {
                    _selectedConcerns.add(value);
                  }
                } else {
                  _selectedConcerns.remove('No particular concern');

                  if (!_selectedConcerns.remove(value)) {
                    _selectedConcerns.add(value);
                  }
                }
              });
            }),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'How sensitive is your skin?',
              'How often do you experience irritation from skincare products?',
            ),
            _buildSingleChoice(_sensitivityOptions, _sensitivity, (value) {
              setState(() {
                _sensitivity = value;
              });
            }),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Your current skincare routine',
              'Tell us which basic skincare products you currently use.',
            ),
            ..._skincareRoutine.keys.map(_buildRoutineQuestion),
          ],
        );

      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'What products interest you?',
              'Choose the categories you would like SkinAI to recommend.',
            ),
            _buildMultipleChoice(_productCategories, _selectedCategories, (
              value,
            ) {
              setState(() {
                if (!_selectedCategories.remove(value)) {
                  _selectedCategories.add(value);
                }
              });
            }),
            const SizedBox(height: 28),
            const Text(
              'What is your preferred budget per product?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            _buildSingleChoice(_budgetOptions, _budget, (value) {
              setState(() {
                _budget = value;
              });
            }),
          ],
        );

      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Your lifestyle and habits',
              'Tell us about your outdoor activities and sunscreen habits.',
            ),
            const Text(
              'How often do you spend time outdoors?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            _buildSingleChoice(_outdoorOptions, _outdoorExposure, (value) {
              setState(() {
                _outdoorExposure = value;
              });
            }),
            const SizedBox(height: 28),
            const Text(
              'How often do you use sunscreen when going outdoors?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            _buildSingleChoice(_sunscreenOptions, _sunscreenOutdoorUse, (
              value,
            ) {
              setState(() {
                _sunscreenOutdoorUse = value;
              });
            }),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lavenderBackground,
      appBar: AppBar(
        title: const Text(
          'Skin Questionnaire',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${_currentQuestion + 1} of 6',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                      Text(
                        '${((_currentQuestion + 1) / 6 * 100).round()}%',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: (_currentQuestion + 1) / 6,
                      minHeight: 7,
                      backgroundColor: Colors.white,
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _questionTitles[_currentQuestion],
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildQuestionContent(),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              decoration: const BoxDecoration(color: Colors.white),
              child: Row(
                children: [
                  if (_currentQuestion > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _previousQuestion,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryPurple,
                          minimumSize: const Size(0, 50),
                          side: const BorderSide(color: AppTheme.primaryPurple),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _nextQuestion,
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _currentQuestion == 5
                                  ? 'Save Answers'
                                  : 'Continue',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
