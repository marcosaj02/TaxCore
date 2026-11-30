@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Endereço - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_ADDR
  as projection on ZR_TXO_ADDR
{
  key AddrUuid,
      CnpjUuid,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_ADDRTYPE', element: 'Code' }, useForValidation: true } ]
      AddrType,
      Country,
      Uf,
      MunicipalityCode,
      City,
      District,
      Street,
      HouseNo,
      Complement,
      PostalCode,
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
