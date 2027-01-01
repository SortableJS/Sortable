#!/usr/bin/env bash

# Ruta al archivo TypeScript que se debe parchear
TARGET_FILE="Sortable.ts"

# 1. Verificar si el archivo existe
if [ ! -f "$TARGET_FILE" ]; then
    echo "❌ Error: No se encontró el archivo '$TARGET_FILE' en el directorio actual."
    exit 1
fi

echo "🔍 Verificando funciones y estructuras en $TARGET_FILE..."

# 2. Comprobar si existen las funciones clave
HAS_ELEMENT_FROM_POINT=$(grep -c "elementFromPoint" "$TARGET_FILE")
HAS_GET_NEAREST=$(grep -c "_getNearestSortable" "$TARGET_FILE")
HAS_ON_MOVE=$(grep -c "_onMove" "$TARGET_FILE")

echo "  - Ocurrencias de elementFromPoint: $HAS_ELEMENT_FROM_POINT"
echo "  - Ocurrencias de _getNearestSortable: $HAS_GET_NEAREST"
echo "  - Ocurrencias de _onMove: $HAS_ON_MOVE"

if [ "$HAS_ELEMENT_FROM_POINT" -eq 0 ] && [ "$HAS_GET_NEAREST" -eq 0 ]; then
    echo "⚠️ Advertencia: No se detectaron las funciones esperadas para aplicar el parche en $TARGET_FILE."
    read -p "¿Deseas continuar de todos modos? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Operación cancelada."
        exit 1
    fi
fi

# 3. Crear una copia de respaldo (Backup)
BACKUP_FILE="${TARGET_FILE}.bak_$(date +%Y%m%d_%H%M%S)"
cp "$TARGET_FILE" "$BACKUP_FILE"
echo "📦 Backup creado en: $BACKUP_FILE"

# 4. Aplicar los parches/modificaciones mediante Node.js
node - << 'NODE_SCRIPT'
const fs = require('fs');
const filePath = 'Sortable.ts';

let content = fs.readFileSync(filePath, 'utf8');
let modified = false;

// A. Parche para la ocultación de ghostEl en elementFromPoint (evita registrar el DIV clonado como destino)
if (content.includes('document.elementFromPoint') && !content.includes('ghostEl.style.display = \'none\'')) {
    content = content.replace(
        /(let\s+target\s*=\s*document\.elementFromPoint\([^)]+\);)/g,
        `if (ghostEl) ghostEl.style.display = 'none';\n\t\t$1\n\t\tif (ghostEl) ghostEl.style.display = '';`
    );
    modified = true;
    echo = console.log('✅ Parche aplicado: Ocultación temporal de ghostEl en elementFromPoint.');
}

// B. Parche para asegurar la resolución del contenedor mediante _getNearestSortable en listas anidadas
if (content.includes('function _getNearestSortable') || content.includes('_getNearestSortable(')) {
    const patchNearest = `
function _getNearestSortable(evt: Event, touch?: Touch): any {
	let el = ((touch || evt).target) as HTMLElement | null;
	while (el && el !== document.body) {
		const sortable = (el as any)['SystemSortable'] || (el as any)['Sortable'] || (el as any)._sortable;
		if (sortable && !sortable.options.disabled) {
			return sortable;
		}
		el = el.parentElement;
	}
	return null;
}
`;
    // Si la función existe como stub o simplificada, se actualiza la comprobación recursiva de parentElement
    if (content.includes('function _getNearestSortable')) {
        content = content.replace(/function _getNearestSortable[\s\S]*?\n\}/, patchNearest.trim());
        modified = true;
        console.log('✅ Parche aplicado: Búsqueda ascendente de contenedor en _getNearestSortable.');
    }
}

if (modified) {
    fs.writeFileSync(filePath, content, 'utf8');
    console.log('🎉 Parche aplicado exitosamente en Sortable.ts');
} else {
    console.log('ℹ️ No se requirieron cambios o las marcas de parche ya estaban presentes.');
}
NODE_SCRIPT

echo "🚀 Proceso finalizado."
