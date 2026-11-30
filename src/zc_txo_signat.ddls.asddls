@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Responsável / Signatário - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_SIGNAT
  as projection on ZR_TXO_SIGNAT
{
  key SigUuid,
      CnpjUuid,
      PersonName,
      Cpf,
      CpfMasked,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_SIGROLE', element: 'Code' }, useForValidation: true } ]
      RoleCode,
      Email,
      Phone,
      IsPrimary,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,

      _Cnpj : redirected to parent ZC_TXO_CNPJ
}
