locals {
  ##########################################
  # VALORES GENERALES
  ##########################################

  address_range = split("/", var.cidr_block)[0]
  subnet_mask = split("/", var.cidr_block)[1]

  reserved_property_names = [
    "cidr_block",
    "ip_range",
    "subnet_mask",
    "name",
    "index",
    "first_ip_address",
    "last_ip_address"
  ]

  ##########################################
  # SEGMENTACION
  ##########################################

  __main_cidr_block_to_segmentation_mask_difference = var.segmentation_subnet_mask - local.subnet_mask

  # para poder obtener los rangos IP del bloque CIDR desde el final hacia atrás, tenemos que calcular la cantidad máxima de subredes que puede haber en el bloque CIDR teniendo en cuenta la diferencia entra la mascara original (local.subnet_mask ) y la mascara de subred para segmentar (var.segmentation_subnet_mask)
  # el numero resultante de esta potencia de 2, es el indice que se usará más adelante para hacer referencia a la segmentacion del rango IP desde el final
  __total_possible_subnets_amount = pow(2, local.__main_cidr_block_to_segmentation_mask_difference)

  # esto funciona
  __subnets = [
    for i in range(0, var.amount_of_subnets) : merge(
      {
        cidr_block = cidrsubnet(
          var.cidr_block, 
          local.__main_cidr_block_to_segmentation_mask_difference,

          # según si se quieren obtener las subredes desde el principio del bloque CIDR o el final, usamos un índice distinto para señalar el rango IP que queremos retornar
          var.reverse ? 
            # si var.reverse vale true, el índice equivale a la cantidad total de rubredes que puede haber dentro del rango, restando i que vale 0,1,2...
            (local.__total_possible_subnets_amount - i) - 1 
          : 
            # si var.reverse vale false, el índice equivale a i que vale 0,1,2...
            i
        )
      },
      {
        # gestión de los posibles atributos extra
        # si no se quieren expandir las listas, con pasar directamente var.extra_attributes es suficiente
        extra_attributes = ! var.strip_lists_accross_subnets ? var.extra_attributes : merge(
          # si se quieren expandir las listas, usamos merge para definir al vuelo los valores que introducir
          local.__extra_attribute_all_except_lists,
          {
            for 
              key, value in local.__extra_attribute_all_lists
            : 
              key => [
                local.__extra_attribute_all_lists[key].list_content[
                  floor(i * local.__extra_attribute_all_lists[key].index_multiple)
                ]
              ]
          }
        )
      },
      {
        # atributos reservados para uso dentro del módulo, para preparar la salida
        reserved_attributes = merge(
          {
            index = i
          },
          # si se quiere aplicar nombrado a las subredes, se averigua si se quiere utilizar el método "relation:" y se calcula
          # se crea un objeto donde cada clave identifica a las posibles multiples relaciones que se quieran utilizar
          var.naming.enable ? {
            for 
              j 
            in 
              var.naming.schema 
            :
              # las claves siguen esta sintaxis:
              # grouped_index:<nombre_propiedad>
              join(
                ":",
                [
                  "grouped_index",
                  split(":",j)[1]
                ]
              # el calculo es un index que va aumentando siempre y cuando el valor del array mencionado se mantenga igual
              # si dicho valor cambia, el index vuelve a 0
              ) => (
                i % local.__extra_attribute_all_lists[
                  split(":",j)[1]
                ].grouped_index_size
              )
              if can(regex("^grouped_index:",j))
          } : {}
        )
      }
    )
  ]
}

