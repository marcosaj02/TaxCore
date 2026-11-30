@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Raízes de CNPJ'
define view entity ZC_TXO_API_ROOT
  as select from ztxo_root
{
  key root_uuid         as RootUuid,
      root_cnpj         as RootCnpj,
      group_name        as GroupName,
      description       as Description,
      profile_type      as ProfileType,
      valid_from        as ValidFrom,
      valid_to          as ValidTo,
      status            as Status,
      last_changed_at   as LastChangedAt
}
where status = 'A' or status = 'I'
