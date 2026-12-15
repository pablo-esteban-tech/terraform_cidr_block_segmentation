# CIDR Block Segmentation - Terraform Module

## Contents

* [Introduccion](#introduccion)
* [Variables de Entrada](#variables)
* [Valores de Salida](#ouputs)
* [Sintaxis de Nombrado](#sintaxis-de-nombrado)
* [Modulos Secundarios](#modulos-secundarios)
* [Ejemplos de Uso](#ejemplos-de-uso)
* [Backlog](#backlog)

## Introduccion

Este módulo de Terraform se utiliza para dividir un bloque CIDR en subredes, indicando la máscara de subred para realizar la segmentación, y la cantidad de subredes que se quieren obtener.

Además, se pueden embeber en los objetos devueltos propiedades extra de cualquier clase, y aplicar nombrado a las subredes en base a una sintaxis bastante completa.

## Variables de Entrada

* [Variables de Segmentación](#variables-segmentacion)
* [Variables para Atributos Extra](#variables-atributos-extra)
* [Variables para Nombrado](#variables-nombrado)

### Variables de Segmentación

Las variables donde se indica la información relativa a la segmentación son las siguientes:

* **cidr_block**: (requerida) El bloque CIDR a utilizar. Ej: 10.0.0.0/16.
* **segmentation_subnet_mask**: (requerida) Número que representa la máscara de subred a utilizar para crear subredes sobre el bloque CIDR indicado en la variable cidr_block.
* **amount_of_subnets**: (requerida) La cantidad de subredes que queremos obtener tras haber aplicado la segmentación del bloque CIDR principal.
* **reverse**: (opcional) Valor booleano que indica si los rangos de las subredes devueltos deben obtenerse desde el principio o desde el final del bloque CIDR proporcionado. Si vale false (valor por defecto), los rangos retornados comenzarán desde el principio e irán incrementando: 

  ```plaintext
  10.0.0.0/24 , 10.0.1.0/24 , 10.0.2.0/24 
  ```

  Si vale false, los rangos retornados comenzarán desde el final e irán disminuyendo:

  ```plaintext
  10.0.255.0/24 , 10.0.254.0/24 , 10.0.253.0/24 
  ``` 

### Variables para Atributos Extra

Es posible indicar una serie de información o atributos que queramos embeber en los valores de salida. Con las siguientes variables podemos aplicar configuración en ese aspecto:

* **extra_attributes**: un map donde podemos indicar cualquier tipo de información. Tanto valores escalares (strings, numbers, bools) como valores complejos (listas, objetos). Se recomienda encarecidamente pasar un map que encapsule a la información.
* **strip_lists_accross_subnets**: Esta variable solo toma efecto si en **extra_attributes** se han pasado listas. Si vale true, entonces la longitud de dichas listas debe ser múltiplo y menor o igual que **amount_of_subnets** , de lo contrario se fallará, ya que los valores de las listas se esparcirán a lo largo de las subredes devueltas. 

El uso de estas variables es opcional pero abre un amplio abanico de posibilidades. 

Por ejemplo, tenemos las siguientes variables:

```plaintext 
amount_of_subnets = 2

extra_attributes = { 
  una_lista = [ "valor1","valor2" ] 
}

strip_lists_accross_subnets = true
```

El resultado en los outputs será: 

```plaintext 
subnets = [ 
  {
    cidr_block = "10.0.0.0/20",
    una_lista = "valor1"
  },
  {
    cidr_block = "10.0.16.0/20",
    una_lista = "valor2"
  }
]
```

Por el contrario, si **strip_lists_accross_subnets** vale false, los arrays no serán expandidos, sino que se incluirán directamente en cada subnet: 

```plaintext 
subnets = [ 
  {
    cidr_block = "10.0.0.0/20",
    una_lista = [ "valor1","valor2" ]
  },
  {
    cidr_block = "10.0.16.0/20",
    una_lista = [ "valor1","valor2" ]
  }
]
```


### Variables para Nombrado

A través de la variable **naming** es posible además crear una propiedad extra en cada subred devuelta, aplicándola un nombre cuya sintaxis es definible por el usuario. Las propiedades de esta variable son:

* **enable**: valor booleano que indica si el nombrado de las subredes deve realizarse o no. Por defecto no se aplica.
* **schema**: una lista donde en cada posicion se indica una cláusula siguiendo la [Sintaxis de Nombrado](#sintaxis-de-nombrado).


## Valores de Salida

Los valores de salida son los siguientes:

* [cidr_block](#cidr_block)
* [subnets](#subnets)
* [subnets_map](#subnets_map)

### cidr_block 

Devuelve la misma string que se le haya pasado a través de la variable **cidr_block**

### subnets 

Devuelve una lista de objetos, donde cada objeto es una de las subredes, e incluye propiedades cono el bloque CIDR, rango IP, máscara de subred, así como otras propiedades extra que se hayan querido añadir a través de extra_properties. Más información en [Ejemplos de Uso](#ejemplos-de-uso).

### subnets_map

Devuelve una representación alternativa de las subredes que puede resultar de ayuda en caso de bucles for_each que requieren un map. Si el nombrado de las subredes está habilitado, entonces las claves de dicho map son los nombres. Si está deshabilitado, las claves son la información de la propiedad **cidr_block**. Los valores son los mismos objetos que en **subnets**


## Sintaxis de Nombrado

Como hemos mencionado, este módulo proporciona una funcionalidad para aplicar nombres a las subredes devueltas. En esta sección detallamos cómo utilizarla correctamente.

* [Explicacion de la Sintaxis](#explicacion-de-la-sintaxis)
* [Ejemplos de Nombrado](#ejemplos-de-nombrado)

### Explicacion de la Sintaxis

Cada cláusula de nombrado que indiquemos debe ser una posición en el array proporcionado a la variable **naming**. 

Las cláusulas siguen una sintaxis **clave:valor** donde las claves son palabras reservadas que indican el comportamiento del valor. 

Las claves de las cláusulas pueden tener una serie de valores restringidos:

* **static**: indica que el valor será una string fija, y no será interpretada, sino impresa tal como el usuario la proporcione en el nombre de las subredes:
  ```plaintext
  "static:una-string-cualquiera"
  ```
* **reserved**: indica que se van a utilizar alguno de los valores reservados que este módulo es capaz de proporcionar:
  * **ip_range**: devuelve la primera IP del rango CIDR de la subred. El. 10.10.2.0:
    ```plaintext
    "reserved:ip_range"
    ```
  * **subnet_mask**: la máscara de subred. Ej. 27:
    ```plaintext
    "reserved:subnet_mask"
    ```
  * **cidr_block**: el bloque CIDR de la subred. Ej. 10.2.2.128/25:
    ```plaintext
    "reserved:cidr_block"
    ```
  * **index**: un número que identifica a cada subred, y se corresponde con el orden en que se devuelven. Por ejemplo, para las siguientes variables:

    ```plaintext
    cidr_block = "10.0.0.0/16"
    segmentation_subnet_mask = 24
    amount_of_subnets = 3
    ```

    El index sería el siguiente:

    ```plaintext
    cidr_block = "10.0.0.0/24" , index = 0
    cidr_block = "10.0.1.0/24" , index = 1
    cidr_block = "10.0.2.0/24" , index = 2
    ```

* **property**: el nombre indicado a continuación debe hacer referencia a una propiedad pasada a través de **extra_attributes**. Si se trata de un array, y **strip_lists_accross_subnets = true**, solo se devolverá la posición de dicho array para cada subnet. Si **strip_lists_accross_subnets = false**, se devuelve en cada subnet el array completo, con las posiciones separadas por '_'.
  ```plaintext
  extra_attributes = {
    una_string = "string1"
  }

  naming = {
    enable = true
    schema = [
      "property:una_string"
    ]
  }
  ```

* **grouped_index**: la propiedad indicada a continuación debe ser un array que provenga de **extra_attributes**, y se devuelve el índice de variación de dicho array con respecto a la cantidad total de subredes que serán devueltas. Tomemos el siguiente ejemplo, donde se pasa un array de 2 posiciones, se indica que debe ser expandido a lo largo de las 4 subredes, y los nombres solo incluyen el grouped_index en funcion de dicho array:

  ```plaintext
  cidr_block = "10.10.0.0/16"
  segmentation_subnet_mask = 24
  amount_of_subnets = 4

  extra_attributes = {
    array_de_2 = [
      "posicion1",
      "posicion2"
    ]
  }
  strip_lists_accross_subnets = true

  naming = {
    enable = true
    schema = [
      "grouped_index:array_de_2"
    ]
  }
  ```

  El resultado será el siguiente, donde se puede apreciar que el grouped_index va aumentando de valor siempre y cuando el valor asignado del array seleccionado no cambie. En cuanto dicho valor cambia y pasa al siguiente, el índica agrupado vuelve a valer 0. Por tanto, seleccionar el grouped_index de un array que tiene la misma longitud que la cantidad de subredes, devolverá para todas las subredes un grouped_index 0:

  ```plaintext
  [ 
    {
      cidr_block = '10.10.0.0/24',
      name='0', 
      array_de_2 = 'valor1'
    }, 
    {
      cidr_block = '10.10.1.0/24', 
      name='1', 
      array_de_2 = 'valor1'
    },
    {
      cidr_block = '10.10.2.0/24',
      name='0',
      array_de_2 = 'valor2'
    },
    {
      cidr_block = '10.10.3.0/24',
      name='1', 
      array_de_2 = 'valor2'
    }
  ]
  ```

### Ejemplos de Nombrado

Por ejemplo, si queremos conseguir uns sintaxis como: subred_publica_<rango_ip>_<index>

```plaintext
naming = {
  enable = true
  schema = [
    "static:subred_publica",
    "reserved:ip_range",
    "reserved:index"
  ]
}
```

Otro ejemplo, en este caso pasamos un array de 2 posiciones, y al querer obtener 4 subredes, el valor del mismo irá cambiando cada 2 subredes, y queremos obtener el valor de dicho array en el nombre de la subred, así como el index agrupado del mismo:

```plaintext
cidr_block = "10.10.0.0/16"
segmentation_subnet_mask = 24
amount_of_subnets = 4

extra_attributes = {
  nombre_proyecto="proyecto1"
  array_de_2 = [
    "posicion1",
    "posicion2"
  ]
}
strip_lists_accross_subnets = true

naming = {
  enable = true
  schema = [
    "static:subred",
    "property:nombre_proyecto",
    "property:array_de_2",
    "grouped_index:array_de_2"
  ]
}
```

Esa configuración devuelve los siguientes nombres:

```plaintext
subred_proyecto1_posicion1_0
subred_proyecto1_posicion1_1
subred_proyecto1_posicion2_0
subred_proyecto1_posicion2_1
```


## Modulos Secundarios

Este módulo utiliza otros módulos para aportar funcionalidad que no tendría sentido embeber en este código:

* **ip_ranges_utils**: es utilizado para obtener la primera y última dirección IP de cada subred, tanto en el formato habitual como convertido a número, haciendo fácil la comparación de unos rangos IP con otros usando operadores numéricos tradicionales.

## Ejemplos de Uso

Si configuramos el módulo con las siguientes variables de entrada:

```hcl
module "segmentation" {
  source = ...

  cidr_block = "10.11.0.0/20"
  segmentation_subnet_mask = 24
  amount_of_subnets = 3

  extra_attributes = {
    availability_zone = [
      "eu-south-2a",
      "eu-south-2b",
      "eu-south-2c"
    ]
  }

  strip_lists_accross_subnets = true

  naming = {
    enable = true
    schema = [
      "static:public_subnet",
      "property:availability_zone",
      "reserved:index"
    ]
  }
}
```

El resultado será el siguiente:

```plaintext
subnets = [
  {
    availability_zone = [
      "eu-south-2a",
    ]
    cidr_block = "10.11.0.0/24"
    first_ip_address = {
      address = "10.11.0.0"
      address_numeric = 168493056
    }
    ip_range = "10.11.0.0"
    last_ip_address   = {
      address = "10.11.0.255"
      address_numeric = 168493311
    }
    name = "public_subnet_eu-south-2a_0"
    subnet_mask = "24"
  },
  {
    availability_zone = [
      "eu-south-2b",
    ]
    cidr_block = "10.11.1.0/24"
    first_ip_address  = {
      address = "10.11.1.0"
      address_numeric = 168493312
    }
    ip_range = "10.11.1.0"
    last_ip_address = {
      address = "10.11.1.255"
      address_numeric = 168493567
    }
    name = "public_subnet_eu-south-2b_1"
    subnet_mask = "24"
  },
  {
    availability_zone = [
      "eu-south-2c",
    ]
    cidr_block = "10.11.2.0/24"
    first_ip_address = {
      address = "10.11.2.0"
      address_numeric = 168493568
    }
    ip_range = "10.11.2.0"
    last_ip_address = {
      address = "10.11.2.255"
      address_numeric = 168493823
    }
    name = "public_subnet_eu-south-2c_2"
    subnet_mask = "24"
  }
]




subnets_map = {
  public_subnet_eu-south-2a_0 = {
    availability_zone = [
      "eu-south-2a",
    ]
    cidr_block = "10.11.0.0/24"
    first_ip_address = {
      address = "10.11.0.0"
      address_numeric = 168493056
    }
    ip_range = "10.11.0.0"
    last_ip_address   = {
      address = "10.11.0.255"
      address_numeric = 168493311
    }
    name = "public_subnet_eu-south-2a_0"
    subnet_mask = "24"
  }

  public_subnet_eu-south-2b_1 = {
    availability_zone = [
      "eu-south-2b",
    ]
    cidr_block = "10.11.1.0/24"
    first_ip_address  = {
      address = "10.11.1.0"
      address_numeric = 168493312
    }
    ip_range = "10.11.1.0"
    last_ip_address = {
      address = "10.11.1.255"
      address_numeric = 168493567
    }
    name = "public_subnet_eu-south-2b_1"
    subnet_mask = "24"
  }

  public_subnet_eu-south-2c_2 = {
    availability_zone = [
      "eu-south-2c",
    ]
    cidr_block = "10.11.2.0/24"
    first_ip_address = {
      address = "10.11.2.0"
      address_numeric = 168493568
    }
    ip_range = "10.11.2.0"
    last_ip_address = {
      address = "10.11.2.255"
      address_numeric = 168493823
    }
    name = "public_subnet_eu-south-2c_2"
    subnet_mask = "24"
  }
}
```

Sin embargo, si deshabilitamos el nombrado, de la siguiente forma:

```hcl
naming = {
  enable = false
  schema = []
}
```

Entonces los objetos de salida son los siguientes, fijarse que esta vez la propiedad name no existe, y las claves de **subnets_map** son los bloques CIDR:

```plaintext
subnets = [
  {
    availability_zone = [
      "eu-south-2a",
    ]
    cidr_block = "10.11.0.0/24"
    first_ip_address = {
      address = "10.11.0.0"
      address_numeric = 168493056
    }
    ip_range = "10.11.0.0"
    last_ip_address   = {
      address = "10.11.0.255"
      address_numeric = 168493311
    }
    subnet_mask = "24"
  },
  {
    availability_zone = [
      "eu-south-2b",
    ]
    cidr_block = "10.11.1.0/24"
    first_ip_address  = {
      address = "10.11.1.0"
      address_numeric = 168493312
    }
    ip_range = "10.11.1.0"
    last_ip_address = {
      address = "10.11.1.255"
      address_numeric = 168493567
    }
    subnet_mask = "24"
  },
  {
    availability_zone = [
      "eu-south-2c",
    ]
    cidr_block = "10.11.2.0/24"
    first_ip_address = {
      address = "10.11.2.0"
      address_numeric = 168493568
    }
    ip_range = "10.11.2.0"
    last_ip_address = {
      address = "10.11.2.255"
      address_numeric = 168493823
    }
    subnet_mask = "24"
  }
]




subnets_map = {
  "10.11.0.0/24" = {
    availability_zone = [
      "eu-south-2a",
    ]
    cidr_block = "10.11.0.0/24"
    first_ip_address = {
      address = "10.11.0.0"
      address_numeric = 168493056
    }
    ip_range = "10.11.0.0"
    last_ip_address   = {
      address = "10.11.0.255"
      address_numeric = 168493311
    }
    subnet_mask = "24"
  }

  "10.11.1.0/24" = {
    availability_zone = [
      "eu-south-2b",
    ]
    cidr_block = "10.11.1.0/24"
    first_ip_address  = {
      address = "10.11.1.0"
      address_numeric = 168493312
    }
    ip_range = "10.11.1.0"
    last_ip_address = {
      address = "10.11.1.255"
      address_numeric = 168493567
    }
    subnet_mask = "24"
  }

  "10.11.2.0/24" = {
    availability_zone = [
      "eu-south-2c",
    ]
    cidr_block = "10.11.2.0/24"
    first_ip_address = {
      address = "10.11.2.0"
      address_numeric = 168493568
    }
    ip_range = "10.11.2.0"
    last_ip_address = {
      address = "10.11.2.255"
      address_numeric = 168493823
    }
    subnet_mask = "24"
  }
}
```

## Backlog

* El código del módulo es extremadamente caótico, requiere un rediseño para ser manejable.