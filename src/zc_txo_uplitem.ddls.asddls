@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Linha da carga - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_UPLITEM
  as projection on ZR_TXO_UPLITEM
{
  key ItemUuid,
      JobUuid,
      RowNo,
      Action,
      Status,
      PayloadJson,
      ErrorText,
      TargetUuid,

      _Job : redirected to parent ZC_TXO_UPLJOB
}
