@EndUserText.label: 'Correção do número do CNPJ'
define abstract entity ZA_TXO_CNPJ_FIX
{
  @EndUserText.label: 'CNPJ correto (14 posições)'
  NewCnpj : abap.char(14);
  @EndUserText.label: 'Motivo da correção'
  Reason  : abap.char(500);
}
