@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Parâmetro fiscal - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_PARAM
  provider contract transactional_query
  as projection on ZR_TXO_PARAM
{
  key ParUuid,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_SCOPE', element: 'Code' }, useForValidation: true } ]
      ScopeType,
      ScopeKey,
      ScopeUuid,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_PARAMCODE', element: 'Code' }, useForValidation: true } ]
      ParamCode,
      ParamValue,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_PARTYPE', element: 'Code' }, useForValidation: true } ]
      DataType,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
