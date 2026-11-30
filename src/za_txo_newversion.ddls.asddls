@EndUserText.label: 'Nova versão de vigência'
define abstract entity ZA_TXO_NEWVERSION
{
  @EndUserText.label: 'Início da nova versão'
  NewFrom : abap.dats;
  @EndUserText.label: 'Motivo'
  Reason  : abap.char(500);
}
