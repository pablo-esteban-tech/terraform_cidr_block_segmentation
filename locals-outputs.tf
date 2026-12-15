locals {
  ##########################################
  # VALORES DE SALIDA
  ##########################################

  # este es el array para mostrar, cuyo valor sale en el output
  # esto devuelve un objeto como el siguiente:

  # subnets = [
  #   + {
  #       + cidr_block    = "10.0.0.0/20"
  #       + ip_range      = "10.0.0.0"
  #       + name          = "subnet_10.0.0.0_20_0"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.0.0"
  #                + address_numeric = 167772160
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.15.255"
  #                + address_numeric = 167776255
  #                }
  #     },
  #   + {
  #       + cidr_block    = "10.0.16.0/20"
  #       + ip_range      = "10.0.16.0"
  #       + name          = "subnet_10.0.0.0_20_1"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.16.0"
  #                + address_numeric = 167776256
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.31.255"
  #                + address_numeric = 167780351
  #                }
  #     },
  #   + {
  #       + cidr_block    = "10.0.32.0/20"
  #       + ip_range      = "10.0.32.0"
  #       + name          = "subnet_10.0.0.0_20_2"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.32.0"
  #                + address_numeric = 167780352
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.47.255"
  #                + address_numeric = 167784447
  #                }
  #     },
  #   + {
  #       + cidr_block    = "10.0.48.0/20"
  #       + ip_range      = "10.0.48.0"
  #       + name          = "subnet_10.0.0.0_20_3"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.48.0"
  #                + address_numeric = 167784448
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.63.255"
  #                + address_numeric = 167788543
  #                }
  #     }
  # ]

  subnets = [
    for i in local.__subnets : merge(
      {
        cidr_block = i.cidr_block 
        ip_range = split("/", i.cidr_block)[0]
        subnet_mask = split("/", i.cidr_block)[1]
        index = i.reserved_attributes.index
      },
      i.extra_attributes,
      # añadimos las propiedades provenientes del modulo ip_ranges_utils, la primera y ultima IP, tanto en string, como convertidos a numero
      {
        first_ip_address = module.subnets_ip_ranges_utils[i.cidr_block].first_ip_address

        last_ip_address = module.subnets_ip_ranges_utils[i.cidr_block].last_ip_address
      },
      # la lógica para incluir un nombre a las subredes, solo si var.naming.enable vale true
      var.naming.enable ? 
        {
          # con join, cada elemento se separa por "_"
          name = join(
            "_",
            [
              for 
                j
              in 
                var.naming.schema 
              : 
                # si comienza con "static:" se imprime el contenido tal cual a partir de :
                can(regex("^static:", j)) ? 
                  split(":", j)[1] 
                : 
                  # checks para reserved: , como index, subnet_mask y ip_range
                  can(regex("^reserved:", j)) ? 
                    # palabra reservada ip_range
                    can(regex("^ip_range$", split(":",j)[1])) ? 
                      # se devuelve el ip_range
                      split("/", i.cidr_block)[0] 
                    : 
                      # palabra reservada subnet_mask
                      can(regex("^subnet_mask$", split(":",j)[1])) ?
                        # se devuelve la subnet_mask
                        split("/", i.cidr_block)[1]

                      :
                        # palabra reservada index
                        can(regex("^index$", split(":",j)[1])) ?
                          # se devuelve el index
                          i.reserved_attributes.index
                        : 
                          # palabra reservada cidr_block
                          can(regex("^cidr_block$", split(":",j)[1])) ?
                            # se devuelve el cidr_block
                            i.cidr_block
                          :
                            # si no coincide con ninguna de las palabras reservadas, no se devuelve nada
                            ""
                  : 
                    # si comienza con "property:" se imprime el contenido de la propiedad a la que se haga referencia
                    can(regex("^property:", j)) ?
                      # averiguar si la propiedad que se quiere obtener es un valor escalar o una lista
                      contains(
                        # si la propiedad es una lista, su nombre debe aparecer en el objeto local.__extra_attribute_all_except_lists
                        # sin embargo antes de usarlo en un contains() debemos convertir el objeto en una lista, quedándonos solo con las claves, donde están los nombres de las propiedades, para eso este bucle
                        [
                          for 
                            key, value 
                          in 
                            local.__extra_attribute_all_except_lists 
                          : 
                            key
                        ], 
                        # el nombre de la propiedad a la que se quiere acceder
                        split(":",j)[1]
                      ) ? 
                        # si la propiedad a la que se quiere acceder es un escalar usar esto
                        join(
                          "_",
                          # se rodea al valor escalar en una lista 
                          [
                            i.extra_attributes[
                              split(":",j)[1]
                            ]
                          ]
                        )
                      :
                        # si la propiedad a la que se quiere acceder ya es una lista usar esto, donde no se rodea al valor en una lista
                        # con join(), si strip_lists_accross_subnets = false aunque la lista tenga más de un valor, se concatenan todos, con un "-" de separación
                        join(
                          "_",
                          i.extra_attributes[
                            split(":",j)[1]
                          ]
                        )
                    : 
                      # si comienza con "grouped_index:" se obtiene el valor de grouped_index calculado en __subnets
                      can(regex("^grouped_index:", j)) ?
                        i.reserved_attributes[
                          join(
                            ":",
                            [
                              "grouped_index",
                              split(":",j)[1]
                            ]
                          )
                        ]
                      : 
                        # si no se encuentra la expresión, se devuelve una strng vacía
                        ""
            ]
          )
        } 
      : 
        {}
    )
  ]

  # crear un map para representar las subnets, solo cuando var.naming.enable, donde las claves son el nombre de las subredes en caso de que var.naming.enable valga true, o el cidr block en caso de que valga false:
  # subnets_map = {
  #   + "subnet_10.0.0.0_20_0"  = {
  #       + cidr_block    = "10.0.0.0/20"
  #       + ip_range      = "10.0.0.0"
  #       + name          = "subnet_10.0.0.0_20_0"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.0.0"
  #                + address_numeric = 167772160
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.15.255"
  #                + address_numeric = 167776255
  #                }
  #     }
  #   + "subnet_10.0.16.0_20_1" = {
  #       + cidr_block    = "10.0.16.0/20"
  #       + ip_range      = "10.0.16.0"
  #       + name          = "subnet_10.0.0.0_20_1"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.16.0"
  #                + address_numeric = 167776256
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.31.255"
  #                + address_numeric = 167780351
  #                }
  #     }
  #   + "subnet_10.0.32.0_20_2" = {
  #       + cidr_block    = "10.0.32.0/20"
  #       + ip_range      = "10.0.32.0"
  #       + name          = "subnet_10.0.0.0_20_2"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.32.0"
  #                + address_numeric = 167780352
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.47.255"
  #                + address_numeric = 167784447
  #                }
  #     }
  #   + "subnet_10.0.48.0_20_3" = {
  #       + cidr_block    = "10.0.48.0/20"
  #       + ip_range      = "10.0.48.0"
  #       + name          = "subnet_10.0.0.0_20_3"
  #       + subnet_mask   = "20"
  #       + first_ip_address  = {
  #                + address         = "10.0.48.0"
  #                + address_numeric = 167784448
  #                }
  #       + last_ip_address  = {
  #                + address         = "10.0.63.255"
  #                + address_numeric = 167788543
  #                }
  #     }
  # }
  subnets_map = var.naming.enable ? {
    for 
      i 
    in 
      local.subnets 
    : 
      # si se usan los nombres, la clave son los nombres
      i.name => i
  } : {
    for 
      i 
    in 
      local.subnets 
    : 
      # si no se usan los nombres, la clave son los bloques CIDR
      i.cidr_block => i
  }
}

