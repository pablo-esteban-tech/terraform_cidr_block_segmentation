##########################################
# CONFIG SEGMENTACION
##########################################

variable "cidr_block" {
  type = string
  description = "El bloque CIDR a utilizar. Ej: 10.0.0.0/16"
}

variable "segmentation_subnet_mask" {
  type = number
  description = "La máscara de subred a usar para crear subredes sobre el bloque CIDR indicado en la variable cidr_block."
}

variable "amount_of_subnets" {
  type = number
  description = "La cantidad de subredes que queremos obtener tras haber aplicado la segmentación del bloque CIDR principal."
}

variable "reverse" {
  type = bool 
  description = "Indica si los rangos de las subredes creadas deben obtenerse desde el principio o desde el final del bloque CIDR proporcionado. \nSi vale false, los rangos retornados comenzarán desde el principio e irán incrementando: 10.0.0.0/24 , 10.0.1.0/24 , 10.0.2.0/24 . \nSi vale false, los rangos retornados comenzarán desde el final e irán disminuyendo: 10.0.255.0/24 , 10.0.254.0/24 , 10.0.253.0/24 . Por defecto vale false."
  default = false
}

##########################################
# ATRIBUTOS EXTRA
##########################################

variable "extra_attributes" {
  type = any
  default = {}
  description = "Propiedades adicionales que se quieren proporcionar a las subnets. Se recomienda encarecidamente que se pase un map."
}

variable "strip_lists_accross_subnets" {
  type = bool 
  default = true
  description = "Esta variable solo toma efecto si en var.extra_attributes se han pasado listas. \nSi vale true, entonces la longitud de dichas listas debe ser múltiplo y menor o igual que var.amount_of_subnets , de lo contrario se fallará, ya que los valores de las listas se esparcirán a lo largo de las subredes devueltas. \nEs decir, si var.amount_of_subnets vale 2 tenemos el siguiente valor para var.extra_attributes: { una_lista = ['valor1','valor2'] }\n\nEl resultado será:\nsubnets = [ {cidr_block = '10.0.0.0/20' , una_lista = 'valor1'} , {cidr_block = '10.0.16.0/20' , una_lista = 'valor2'} ]\n\nPor el contrario, si var.strip_lists_accross_subnets vale false, los arrays no serán expandidos, sino que se incluirán directamente en cada subnet: \nsubnets = [ {cidr_block = '10.0.0.0/20' , una_lista = ['valor1','valor2']} , {cidr_block = '10.0.16.0/20' , una_lista = ['valor1','valor2']} ]"
}

##########################################
# NOMBRADO
##########################################

variable "naming" {
  type = object({
   enable = bool 
   schema = optional(list(string))
  })
  default = {
    enable = false
    schema = [ 
      "static:subnet",
      "reserved:ip_range",
      "reserved:subnet_mask",
      "reserved:index"
    ]
  }
  description = "Se indica, en primer lugar, si se quiere crear una propiedad llamada 'name' a cada subred, con la propiedad enable = true . El nombrado también afecta al objeto devuelto subnets_map. Si vale true, las claves de dicho objeto son los nombres de las subredes, si vale false, son los bloques CIDR. \nAdemás se indica opcionalmente el esquema a utilizar para el nombrado de las subredes devueltas, que es un array con palabras clave para indicar los valores a utilizar. Cada valor representado por una posición de la propiedad 'schema' será separado por un '_'.\n\nLos valores posibles para los campos de schema son:\n- static: la string que se indica a continuación se incluirá sin modificaciones en el nombre final.\n- reserved: una serie de palabras reservadas que se pueden utilizar para utilizar propiedades útiles de las subredes(ip_range, subnet_mask, cidr_block, index).\n- property: el nombre indicado a continuación debe hacer referencia a una propiedad pasada a través de var.extra_attributes. Si se trata de un array, y strip_lists_accross_subnets = true, solo se devolverá la posición de dicho array para cada subnet. Si strip_lists_accross_subnets = false, se devuelve en cada subnet el array completo, con las posiciones separadas por '_'.\n- grouped_index: la propiedad indicada a continuación debe ser un array que provenga de var.extra_attributes, y se devuelve el índice de variación de dicho array con respecto a la cantidad total de subredes que serán devueltas. Es decir, si var.amount_of_subnets vale 4, y se utiliza 'grouped_index:array_de_2', que hace referencia a un array de 2 posiciones que vale ['valor1', 'valor2'], las subredes devueltas serán: [ {cidr_block = '10.10.0.0/24' , name='0', array_de_2 = 'valor1'} , {cidr_block = '10.10.1.0/24' , name='1', array_de_2 = 'valor1'} , {cidr_block = '10.10.2.0/24' , name='0', array_de_2 = 'valor2'} , {cidr_block = '10.10.3.0/24' , name='1', array_de_2 = 'valor2'} ] . Es decir, grouped_index va aumentando, por cada subnet en la que el array al que se hace referencia no cambie de valor. Si el array al que se hace referencia tiene la misma cantidad de posiciones que var.amount_of_subnets, entonces grouped_index siempre vale 0. Para poder utilizar grouped_index, var.strip_lists_accross_subnets debe valer true."
}