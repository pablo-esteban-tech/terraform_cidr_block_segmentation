locals {
  ##########################################
  # VALORES DE AYUDA 
  ##########################################

  # como no sabemos de antemano el valor que tendrá var.extra_attributes, usamos este objeto para realizar pruebas sencillas (llamadas "type probes" en ingles) sobre cada propiedad pasada y comprobar si se trata de valores escalares o complejos

  # el resultado es algo como lo siguiente:

  # + __extra_attribute_type_probes  = {
  #   + otro_array_de_4 = {
  #       + is_list   = true
  #       + is_scalar = false
  #     }
  #   + un_array_de_3   = {
  #       + is_list   = true
  #       + is_scalar = false
  #     }
  #   + un_map          = {
  #       + is_list   = false
  #       + is_scalar = false
  #     }
  #   + una_string      = {
  #       + is_list   = false
  #       + is_scalar = true
  #     }
  # }

  # como vemos, dependiendo del tipo de dato, los valores devueltos son distintos:

  # - escalares: 
  #     is_list: false 
  #     is_scalar: true 
  # - listas: 
  #     is_list: true 
  #     is_scalar: false
  # - maps: 
  #     is_list: false 
  #     is_scalar: false

  __extra_attribute_type_probes = {
    for 
      key, value in var.extra_attributes 
    : 
      key => {
        # se comprueba si los valores son escalares intentando pasarlos a string
        is_scalar = can(tostring(value))
        # se comprueba si los valores son escalares intentando pasarlos a list, en el caso de un map no se podrá
        is_list = can(tolist(value))
      }
  }

  
  # este objeto utiliza como base a local.__extra_attribute_type_probes y solamente almacena la longitud de los valores proporcionados en var.extra_attributes que sean listas 
  # además se comprueba si la longitud de las mismas es múltiplo de var.amount_of_subnets usando la propiedad is_multiple_of_amount_of_subnets
  # si no es múltiplo, uno de los pre-checks falla, ya que no es posible estirar las propiedades que sean listas para acomodarse a la cantidad de subnets que se quieren obtener

  # por ejemplo, para un valor como el siguiente: 

  # extra_attributes = {
  #     un_array_de_3 = [1,2,3]
  #     otro_array_de_4 = [1,2,3,4]
  #     # otro_array_de_2 = [1,2]
  #     una_string = "string cualquiera"
  #     un_map = {
  #         algo = "valor_de_algo"
  #         algo2 = "valor_de_algo2"
  #     }
  # }

  # El output es el siguiente: 

  # + __extra_attribute_list_lengths = {
  #   + otro_array_de_4 = {
  #       + is_multiple_of_amount_of_subnets = false
  #       + length                           = 4
  #     }
  #   + otro_array_de_6 = {
  #       + is_multiple_of_amount_of_subnets = true
  #       + length                           = 6
  #     }
  #   + un_array_de_3   = {
  #       + is_multiple_of_amount_of_subnets = true
  #       + length                           = 3
  #     }
  # }

  __extra_attribute_list_lengths = {
    for 
      # se utiliza el array anteriormente creado
      key, value in local.__extra_attribute_type_probes
    : 
      # se obtiene la longitud de la propiedad correcta en var.extra_attributes
      key => {
        length = length(var.extra_attributes[key])

        is_multiple_of_amount_of_subnets = var.amount_of_subnets % length(var.extra_attributes[key]) == 0
      } 
      # solamente se incluyen aquellas propiedades que sean listas
      if value.is_list == true && value.is_scalar == false 
  }

  __extra_attribute_all_except_lists = {
    for 
      # se utiliza el array anteriormente creado
      key, value in local.__extra_attribute_type_probes
    : 
      key => var.extra_attributes[key]
      # solamente se incluyen aquellas propiedades que sean listas
      if value.is_list == false
  }

  __extra_attribute_all_lists = {
    for 
      # se utiliza el array anteriormente creado
      key, value in local.__extra_attribute_type_probes
    : 
      key => {
        # calculamos el indica por el que obtener el contenido de la lista en caso de que strip_lists_accross_subnets = true
        index_multiple = (
          local.__extra_attribute_list_lengths[key].length == var.amount_of_subnets ? 
            1 
          : 
            local.__extra_attribute_list_lengths[key].length > var.amount_of_subnets ?  
              (var.amount_of_subnets / local.__extra_attribute_list_lengths[key].length) 
            : 
              1 / (var.amount_of_subnets / local.__extra_attribute_list_lengths[key].length)
        )
        
        # el contenido de la lista
        list_content = var.extra_attributes[key]

        # esta propiedad solo es usada en caso de que este array sea usado con "grouped_index:" en var.naming.schema
        grouped_index_size = var.amount_of_subnets / local.__extra_attribute_list_lengths[key].length
      }
      # solamente se incluyen aquellas propiedades que sean listas
      if value.is_list == true && value.is_scalar == false 
  }
}

