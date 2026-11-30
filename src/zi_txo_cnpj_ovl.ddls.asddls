@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'CNPJ - conferência de vigência (leitura)'
define view entity ZI_TXO_CNPJ_OVL
  as select from ztxo_cnpj
{
  key cnpj_uuid  as CnpjUuid,
      cnpj       as Cnpj,
      status     as Status,
      valid_from as ValidFrom,
      valid_to   as ValidTo
}
