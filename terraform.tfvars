# un ejemplo de varibales para uso con este modulo

cidr_block="10.0.0.0/16"

segmentation_subnet_mask=20

amount_of_subnets=6

extra_attributes = {
    un_array_de_3 = [
        "valor1",
        "valor2",
        "valor3"
    ]
    un_array_de_6 = [
        "valor1-2",
        "valor2-2",
        "valor3-2",
        "valor4-2",
        "valor5-2",
        "valor6-2"
    ]
    una_string = "una string cualquiera"
    un_map = {
        algo = "valor_de_algo"
        algo2 = "valor_de_algo2"
    }
}

naming = {
  enable = true
  schema = [ 
    "static:public_subnet",
    "reserved:ip_range",
    "reserved:subnet_mask",
    "reserved:index",
    "property:una_string",
    "property:un_array_de_6",
    "grouped_index:un_array_de_3",
    "grouped_index:un_array_de_6"
  ]
}