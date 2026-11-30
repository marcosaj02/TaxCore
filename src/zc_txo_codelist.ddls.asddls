@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Listas técnicas - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_CODELIST
  provider contract transactional_query
  as projection on ZR_TXO_CODELIST
{
  key ClUuid,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_LISTNAME', element: 'ListName' }, useForValidation: false } ]
      ListName,
      Code,
      Description,
      SortNo,
      ParentCode,
      IsActive,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
