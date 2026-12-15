resource "null_resource" "pre_check_segmentation_subnet_mask_length" {
  lifecycle {
    precondition {
      condition = var.segmentation_subnet_mask > local.subnet_mask

      error_message = "ERROR: la máscara de subred proporcionada en var.segmentation_subnet_mask (${var.segmentation_subnet_mask}) es menor o igual que la máscara de subred del bloque CIDR principal (${local.subnet_mask})."
    }
  }
}


resource "null_resource" "pre_check_extra_attributes_lists_are_multiples_of_amount_of_subnets" {
  lifecycle {
    precondition {
      # se comprueba si alguna de las propiedades is_multiple_of_amount_of_subnets del array local.__extra_attribute_list_lengths vale false, y en caso afirmativo, se falla
      condition = ! contains(
        # este bucle devuelve un array como el siguiente, donde solamente se recoge la propiedad is_multiple_of_amount_of_subnets del array local.__extra_attribute_list_lengths : [false, true, false, false]
        [
          for 
            key, value in local.__extra_attribute_list_lengths 
          :
            value.is_multiple_of_amount_of_subnets
        ],
        false
      )

      error_message = "ERROR: alguno de las listas proporcionadas en var.extra_attributes tiene una longitud incorrecta. Todas las listas deben tener una longitud múltiplo de var.amount_of_subnets para poder acomodarlas a la cantidad de subnets que quieren obtenerse."
    }
  }

  # usando count conseguimos que esta condicion solo influya en el resultado, y pueda detener la ejecucion, si var.strip_lists_accross_subnets vale true
  count = var.strip_lists_accross_subnets ? 1 : 0
}

resource "null_resource" "pre_check_extra_attributes_lists_are_less_than_or_equal_to_amount_of_subnets" {
  depends_on = [ 
    null_resource.pre_check_extra_attributes_lists_are_multiples_of_amount_of_subnets
  ]

  lifecycle {
    precondition {
      # se comprueba si alguna de las propiedades length del array local.__extra_attribute_list_lengths vale más que var.amount_of_subnets, y en caso afirmativo, se falla
      # este bucle devuelve un array donde solamente se recoge la propiedad length del array local.__extra_attribute_list_lengths en aquellos casos que sea mayor que var.amount_of_subnets
      # si la longitud es mayor a 0, fallamos
      condition = length(
        [
          for 
            key, value in local.__extra_attribute_list_lengths 
          :
            value.length
            if value.length > var.amount_of_subnets
        ]
      ) == 0

      error_message = "ERROR: alguna de las listas indicadas en var.extra_attributes tiene una longitud mayor que var.amount_of_subnets . De momento esto no está permitido."
    }
  }

  # usando count conseguimos que esta condicion solo influya en el resultado, y pueda detener la ejecucion, si var.strip_lists_accross_subnets vale true
  count = var.strip_lists_accross_subnets ? 1 : 0
}

resource "null_resource" "pre_check_extra_attributes_properties_collision_with_reserved_words" {
  lifecycle {
    precondition {            
      # comprobamos si el array interior devuelve algun true, indicando que alguna de las propiedades de var.extra_attributes coincide con local.reserved_property_names, y en caso afirmativo se falla
      condition = ! contains([
        for i in local.reserved_property_names : 
          contains(
            [
              for key, value in var.extra_attributes : key
            ],
            i
          )
        ],
        true
      )

      error_message = "ERROR: alguna de las propiedades facilitada en var.extra_attributes tiene el mismo nombre que alguna de las propiedades reservadas: [cidr_block, ip_range, subnet_mask, name, index, first_ip_address, last_ip_address]. Cambia el nombre de la propiedad o propiedades conflictivas."
    }
  }
}

resource "null_resource" "pre_check_naming_reserved_words" {
  lifecycle {
    precondition {
      condition = ! contains(
        [
          for i in var.naming.schema : 
            contains(
              [
                for 
                  j 
                in 
                  local.reserved_property_names 
                : 
                  j
              ],
              split(":", i)[1]
            )
            if can(regex("^reserved:", i))
        ],
        false
      )

      error_message = "ERROR: alguna de las indicaciones de var.naming.schema tiene una sintaxis incorrecta, porque utiliza el prefijo 'reserved:' pero a continuación no se incluye ninguna de las palabras reservadas permitidas: [cidr_block, ip_range, subnet_mask, index, first_ip_address, last_ip_address]"
    }
  }

  # el uso de este recurso depende de si var.naming.enable vale true o no
  count = var.naming.enable ? 1 : 0
}

resource "null_resource" "pre_check_naming_grouped_index_used_when_strip_lists_accross_subnets" {
  lifecycle {
    precondition {
      condition = (
        # o bien var.strip_lists_accross_subnets vale false y la cantidad de ocurrencias de grouped_index es == 0, o bien var.strip_lists_accross_subnets vale true y la cantidad de ocurrencias de grouped_index es >= 0
        var.strip_lists_accross_subnets 
        && 
          length(
            [
              for 
                i 
              in 
                var.naming.schema
              : 
                i 
                if can(regex("^grouped_index:", i)) 
            ]
          ) >= 0
      ) || (
        ! var.strip_lists_accross_subnets
        && 
        length(
            [
              for 
                i 
              in 
                var.naming.schema
              : 
                i 
                if can(regex("^grouped_index:", i)) 
            ]
        ) == 0
      )

      error_message = "ERROR: en var.naming.schema, no se puede utilizar propiedades de tipo 'grouped_index' cuando var.strip_lists_accross_subnets vale false"
    }
  }

  # el uso de este recurso depende de si var.naming.enable vale true o no
  count = var.naming.enable ? 1 : 0
}

resource "null_resource" "pre_check_naming_grouped_index_user_correct_names" {
  depends_on = [ 
    null_resource.pre_check_naming_grouped_index_used_when_strip_lists_accross_subnets
  ]

  lifecycle {
    precondition {
      condition = ! contains(
        [
          for i in var.naming.schema : 
            contains(
              [
                for 
                  key, value
                in 
                  local.__extra_attribute_all_lists 
                : 
                  key
              ],
              split(":", i)[1]
            )
            if can(regex("^grouped_index:", i))
        ],
        false
      )

      error_message = "ERROR: alguna de las propiedades indicadas en los campos grouped_index de var.naming.schema no es una lista. Deben tratarse de listas y var.strip_lists_accross_subnets debe valer true."
    }
  }

  # el uso de este recurso depende de si var.naming.enable vale true o no
  count = var.naming.enable && var.strip_lists_accross_subnets ? 1 : 0
}

resource "null_resource" "pre_check_naming_property_correct_names" {
  depends_on = [ 
    null_resource.pre_check_extra_attributes_properties_collision_with_reserved_words
  ]

  lifecycle {
    precondition {
      condition = ! contains(
        [
          for i in var.naming.schema : 
            contains(
              [
                for 
                  key, value
                in 
                  local.__extra_attribute_type_probes 
                : 
                  key
              ],
              split(":", i)[1]
            )
            if can(regex("^property:", i))
        ],
        false
      )

      error_message = "ERROR: alguna de las propiedades indicadas en los campos property de var.naming.schema no coincide con el nombre de una propiedad indicada en var.extra_attributes."
    }
  }

  # el uso de este recurso depende de si var.naming.enable vale true o no
  count = var.naming.enable ? 1 : 0
}