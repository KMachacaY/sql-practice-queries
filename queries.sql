 
CREATE TABLE clientes (
    cliente_id INT PRIMARY KEY,
    nombre VARCHAR(100),
    ciudad VARCHAR(100),
    fecha_registro DATE
);

CREATE TABLE categorias (
    categoria_id INT PRIMARY KEY,
    nombre_categoria VARCHAR(100)
);

CREATE TABLE productos (
    producto_id INT PRIMARY KEY,
    nombre_producto VARCHAR(100),
    categoria_id INT,
    precio DECIMAL(10,2),
    FOREIGN KEY (categoria_id)
        REFERENCES categorias(categoria_id)
);

CREATE TABLE pedidos (
    pedido_id INT PRIMARY KEY,
    cliente_id INT,
    fecha_pedido DATE,
    FOREIGN KEY (cliente_id)
        REFERENCES clientes(cliente_id)
);

CREATE TABLE detalle_pedidos (
    detalle_id INT PRIMARY KEY,
    pedido_id INT,
    producto_id INT,
    cantidad INT,
    FOREIGN KEY (pedido_id)
        REFERENCES pedidos(pedido_id),
    FOREIGN KEY (producto_id)
        REFERENCES productos(producto_id)
);

INSERT INTO clientes VALUES
(1,'Ana','Madrid','2023-01-10'),
(2,'Luis','Barcelona','2023-02-15'),
(3,'Marta','Valencia','2023-03-20'),
(4,'Pedro','Madrid','2023-04-05'),
(5,'Sofia','Sevilla','2023-05-12'),
(6,'Marcela','Sevilla','2023-06-24');

INSERT INTO categorias VALUES
(1,'Electronica'),
(2,'Hogar'),
(3,'Deportes');

INSERT INTO productos VALUES
(1,'Laptop',1,1200),
(2,'Monitor',1,300),
(3,'Teclado',1,50),
(4,'Silla Oficina',2,200),
(5,'Lampara',2,40),
(6,'Bicicleta',3,800),
(7,'Mancuernas',3,100);

INSERT INTO pedidos VALUES
(1,1,'2024-01-10'),
(2,2,'2024-01-11'),
(3,1,'2024-01-15'),
(4,3,'2024-02-01'),
(5,4,'2024-02-10'),
(6,5,'2024-02-15');

INSERT INTO detalle_pedidos VALUES
(1,1,1,1),
(2,1,3,2),
(3,2,2,1),
(4,2,5,3),
(5,3,1,1),
(6,4,7,4),
(7,4,3,2),
(8,5,4,1),
(9,6,1,1),
(10,6,2,2);

--SOLUCION
-- 1. Muestra los productos vendidos con su categoría y cantidad total de unidades vendidas
SELECT sub.nombre_producto AS 'Nombre del producto', sub.nombre_categoria AS 'Nombre de categoría', sub.precio AS 'Precio', SUM(de.cantidad) AS 'Cantidad total vendida' 
FROM (
    SELECT pr.producto_id AS id, pr.nombre_producto AS nombre_producto, ca.nombre_categoria AS nombre_categoria, pr.precio AS precio
    FROM productos pr
    JOIN categorias ca ON pr.categoria_id = ca.categoria_id
) AS sub
JOIN detalle_pedidos de ON de.producto_id = sub.id
GROUP BY sub.id, sub.nombre_producto, sub.nombre_categoria, sub.precio
ORDER BY sub.id;

-- 2. Muestra cada pedido con los datos del cliente y la cantidad de productos distintos en ese pedido
SELECT sub.pedido_id, cl.nombre, cl.ciudad, sub.fecha_pedido, sub.cantidad_total 
FROM (
    SELECT COUNT(de.pedido_id) AS cantidad_total, pe.cliente_id AS cliente_id, pe.pedido_id AS pedido_id, pe.fecha_pedido AS fecha_pedido
    FROM pedidos pe
    JOIN detalle_pedidos de ON pe.pedido_id = de.pedido_id
    GROUP BY pe.pedido_id, pe.cliente_id, pe.fecha_pedido
) AS sub
JOIN clientes cl ON cl.cliente_id = sub.cliente_id;

-- 3. Muestra todos los clientes con sus pedidos, incluyendo los que no tienen ninguno
SELECT cl.nombre AS 'nombre del cliente', cl.ciudad, pe.fecha_pedido
FROM clientes cl
LEFT JOIN pedidos pe
ON pe.cliente_id = cl.cliente_id;

-- 4. Muestra las ciudades con más de un cliente registrado y su cantidad
SELECT cl.ciudad AS 'Ciudad', COUNT(cl.cliente_id) AS 'Cantidad de clientes'
FROM clientes cl
GROUP BY cl.ciudad
HAVING COUNT(cl.cliente_id) > 1;

-- 5. Muestra los productos cuya cantidad total vendida supera las 3 unidades
SELECT pr.nombre_producto AS 'Nombre del producto', SUM(de.cantidad) AS 'Total de unidades vendidas'
FROM productos pr
JOIN detalle_pedidos de ON pr.producto_id = de.producto_id
GROUP BY pr.producto_id, pr.nombre_producto
HAVING SUM(de.cantidad) > 3; 

-- 6. Muestra los clientes cuyo gasto total supera el promedio general de gasto por cliente
SELECT 
    cl.nombre,
    SUM(de.cantidad * pr.precio) AS gasto_total,
    (
        SELECT AVG(gasto_por_cliente)
        FROM (
            SELECT SUM(de2.cantidad * pr2.precio) AS gasto_por_cliente
            FROM pedidos pe2
            JOIN detalle_pedidos de2 ON de2.pedido_id = pe2.pedido_id
            JOIN productos pr2 ON pr2.producto_id = de2.producto_id
            GROUP BY pe2.cliente_id
        ) AS promedios
    ) AS promedio_general
FROM clientes cl
JOIN pedidos pe ON pe.cliente_id = cl.cliente_id
JOIN detalle_pedidos de ON de.pedido_id = pe.pedido_id
JOIN productos pr ON pr.producto_id = de.producto_id
GROUP BY cl.cliente_id, cl.nombre
HAVING SUM(de.cantidad * pr.precio) > (
    SELECT AVG(gasto_por_cliente)
    FROM (
        SELECT SUM(de2.cantidad * pr2.precio) AS gasto_por_cliente
        FROM pedidos pe2
        JOIN detalle_pedidos de2 ON de2.pedido_id = pe2.pedido_id
        JOIN productos pr2 ON pr2.producto_id = de2.producto_id
        GROUP BY pe2.cliente_id
    ) AS promedios
);

-- 7. Muestra los productos que nunca fueron incluidos en ningún pedido
SELECT pr.nombre_producto, ca.nombre_categoria
FROM productos pr
JOIN categorias ca ON ca.categoria_id = pr.categoria_id
WHERE pr.producto_id NOT IN (
  SELECT producto_id 
  FROM detalle_pedidos
);

-- 8. Muestra el ranking de clientes ordenados por su gasto total de mayor a menor
SELECT RANK() OVER (ORDER BY sub.gasto_por_cliente DESC) AS Ranking, cl.nombre, cl.ciudad, cl.fecha_registro, sub.gasto_por_cliente AS 'Gasto por cliente'
FROM (
	SELECT SUM(de2.cantidad * pr2.precio) AS gasto_por_cliente, pe2.cliente_id AS cliente_id
	FROM pedidos pe2
	JOIN detalle_pedidos de2 ON de2.pedido_id = pe2.pedido_id
	JOIN productos pr2 ON pr2.producto_id = de2.producto_id
	GROUP BY pe2.cliente_id
) AS sub
JOIN clientes cl
ON cl.cliente_id = sub.cliente_id;

-- 9. Muestra el ranking de productos por precio dentro de cada categoría
SELECT pr.producto_id AS id, pr.nombre_producto AS nombre_producto, ca.nombre_categoria AS nombre_categoria, pr.precio AS precio, RANK() OVER (PARTITION BY ca.categoria_id ORDER BY pr.precio) AS 'Ranking por precio'
FROM productos pr
JOIN categorias ca
ON pr.categoria_id = ca.categoria_id;

-- 10. Muestra los clientes que han realizado más de un pedido usando un CTE
WITH pedidos_por_cliente AS (
    SELECT cl.nombre, COUNT(pe.pedido_id) AS cantidad_pedidos 
    FROM clientes cl
    JOIN pedidos pe ON cl.cliente_id = pe.cliente_id
    GROUP BY cl.cliente_id, cl.nombre
)
SELECT nombre, cantidad_pedidos
FROM pedidos_por_cliente
WHERE cantidad_pedidos > 1;

-- 11. Muestra el monto total generado por cada categoría ordenado de mayor a menor
SELECT ca.nombre_categoria AS 'Categoría', SUM(de.cantidad * pr.precio) AS 'Monto total'
FROM categorias ca
JOIN productos pr ON pr.categoria_id = ca.categoria_id
JOIN detalle_pedidos de ON de.producto_id = pr.producto_id
GROUP BY ca.categoria_id, ca.nombre_categoria
ORDER BY SUM(de.cantidad * pr.precio) DESC;

-- 12. Muestra cada producto con su precio y el precio promedio de su categoría, indicando si está por encima o por debajo
SELECT 
    pr.nombre_producto AS 'Producto',
    ca.nombre_categoria AS 'Categoría',
    pr.precio AS 'Precio',
    ROUND(AVG(pr.precio) OVER (PARTITION BY ca.categoria_id), 2) AS 'Promedio categoría',
    CASE 
        WHEN pr.precio > AVG(pr.precio) OVER (PARTITION BY ca.categoria_id) THEN 'Por encima'
        WHEN pr.precio < AVG(pr.precio) OVER (PARTITION BY ca.categoria_id) THEN 'Por debajo'
        ELSE 'En el promedio'
    END AS 'Posición'
FROM productos pr
JOIN categorias ca ON ca.categoria_id = pr.categoria_id;

-- 13. Muestra los clientes que compraron en más de una categoría distinta y cuántas categorías visitaron
SELECT cl.nombre AS 'Cliente', COUNT(DISTINCT ca.categoria_id) AS 'Categorías distintas'
FROM clientes cl
JOIN pedidos pe ON pe.cliente_id = cl.cliente_id
JOIN detalle_pedidos de ON de.pedido_id = pe.pedido_id
JOIN productos pr ON pr.producto_id = de.producto_id
JOIN categorias ca ON ca.categoria_id = pr.categoria_id
GROUP BY cl.cliente_id, cl.nombre
HAVING COUNT(DISTINCT ca.categoria_id) > 1;