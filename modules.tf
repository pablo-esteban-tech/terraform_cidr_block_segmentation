###################################
# IP_RANGES_UTILS
###################################


# con ip_ranges_utils obtenemos info relacionada con la 1era y la ultima IP de los rangos IP que se le pasan, este módulo devuelve un objeto como el siguiente, donde para hacer referencia a una cierta subred, hay que usar el cidr_block: module.subnets_ip_ranges_utils[<referencia_subred>.cidr_block]
#       {
#       + "10.0.0.0/20"  = {
#           + cidr_block       = "10.0.0.0/20"
#           + first_ip_address = {
#               + address         = "10.0.0.0"
#               + address_numeric = 167772160
#             }
#           + last_ip_address  = {
#               + address         = "10.0.15.255"
#               + address_numeric = 167776255
#             }
#         }
#       + "10.0.16.0/20" = {
#           + cidr_block       = "10.0.16.0/20"
#           + first_ip_address = {
#               + address         = "10.0.16.0"
#               + address_numeric = 167776256
#             }
#           + last_ip_address  = {
#               + address         = "10.0.31.255"
#               + address_numeric = 167780351
#             }
#         }
module "subnets_ip_ranges_utils" {
  # TODO cambiar esto para que se obtenga de un repo de git
  source = "../ip_ranges_utils"
  # bucle que crea un map con un objeto por cada subred, ya que for_each requiere un map o tupla de strings
  for_each = {
    for 
      i 
    in
      local.__subnets 
    :
      # la clave es el cidr_block
      i.cidr_block => i
  }
  
  cidr_block = each.value.cidr_block
}