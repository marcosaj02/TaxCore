@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Raiz de CNPJ - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_ROOT
  provider contract transactional_query
  as projection on ZR_TXO_ROOT
{
  key RootUuid,
      RootCnpj,
      GroupName,
      Description,
      ProfileType,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
