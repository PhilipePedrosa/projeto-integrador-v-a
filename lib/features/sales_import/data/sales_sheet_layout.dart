enum SalesColumn {
  saleNumber('Venda', ['venda', 'numero da venda', 'cupom']),
  soldAt('Data', ['data', 'data e hora']),
  document('CPF/CNPJ', ['cpf/cnpj', 'documento', 'cpf', 'cnpj']),
  fuel('Combustível', ['combustivel', 'produto']),
  liters('Litros', ['litros', 'litragem', 'quantidade']),
  amount('Valor', ['valor', 'valor total', 'total']),
  unitPrice('Preço unitário', ['preco unitario', 'valor unitario']);

  const SalesColumn(this.label, this.headers);

  final String label;
  final List<String> headers;

  bool get isOptional => this == unitPrice;
}
