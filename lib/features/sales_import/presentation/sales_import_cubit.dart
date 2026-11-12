import 'package:conecta/features/sales_import/domain/import_sales.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_picker.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_reader.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SalesImportCubit extends Cubit<SalesImportState> {
  SalesImportCubit({
    required this._importSales,
    required this._picker,
    required this._reader,
  }) : super(const SalesImportState());

  final ImportSales _importSales;
  final SalesSheetPicker _picker;
  final SalesSheetReader _reader;

  Future<void> load() async {
    emit(state.copyWith(recentImports: await _importSales.recentImports()));
  }

  Future<void> pickFile() async {
    final file = await _picker.pick();

    if (file == null) {
      return;
    }

    try {
      emit(state.copyWith(sheet: _reader.read(file)));
    } on UnreadableSheet catch (error) {
      emit(state.copyWith(errorMessage: error.message));
    }
  }

  Future<void> import() async {
    final sheet = state.sheet;

    if (sheet == null) {
      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final result = await _importSales.execute(sheet);

      emit(state.copyWith(isBusy: false, result: result));
    } on UnknownFuels catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage:
              'Cadastre antes os combustíveis ${error.names.join(', ')}.',
        ),
      );
    } on Exception {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Não foi possível importar a planilha. Tente de novo.',
        ),
      );
    }
  }
}
