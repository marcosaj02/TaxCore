@EndUserText.label: 'Parâmetro da ação Carregar arquivo'
define root abstract entity ZA_TXO_UPLOAD_PARAM
{
  @UI.hidden: true
  dummy : abap_boolean;

  _File : association [1] to ZA_TXO_UPLOAD on 1 = 1;
}
