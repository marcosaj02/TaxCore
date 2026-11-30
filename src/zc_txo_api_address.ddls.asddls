@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Endereço'
define view entity ZC_TXO_API_ADDRESS
  as select from ztxo_addr
{
  key addr_uuid          as AddrUuid,
      cnpj_uuid          as CnpjUuid,
      addr_type          as AddrKind,
      country            as Country,
      uf                 as Uf,
      municipality_code  as MunicipalityCode,
      city               as City,
      district           as District,
      street             as Street,
      house_no           as HouseNo,
      complement         as Complement,
      postal_code        as PostalCode,
      valid_from         as ValidFrom,
      valid_to           as ValidTo,
      status             as Status,
      last_changed_at    as LastChangedAt
}
where status = 'A' or status = 'I'
