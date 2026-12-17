SET NAMES utf8mb4;
CREATE DATABASE supermercado CHARACTER SET utf8mb4;
USE supermercado;

CREATE TABLE productos (
    codigo VARCHAR(16) PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    categoria VARCHAR(50) NOT NULL,
    precio DECIMAL(10, 2) NOT NULL CHECK (precio > 0)
);

INSERT INTO productos (codigo, nombre, categoria, precio) VALUES
    ('ARR001', 'Arroz 1 kg', 'Abarrotes', 1.35),
    ('LEC001', 'Leche entera 1 L', 'Lácteos', 1.20),
    ('JAB001', 'Jabón 100 g', 'Higiene', 0.90);
