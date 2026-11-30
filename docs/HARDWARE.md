# Hardware reference

Values below are supplied as project context unless noted as observed during initialization. Virtual memory expansion is not physical RAM.

## Research laptop

| Component | Reference |
|---|---|
| OS / shell | Windows / PowerShell |
| CPU | Intel Core i7-10610U, 4 physical cores, 8 logical processors |
| Memory | 32 GB RAM (project-provided; environment script observed 31.78 GB physical memory) |
| GPU | Intel UHD integrated graphics; no dedicated high-performance GPU |
| Storage | 256 GB NVMe SSD, limited remaining space |

Initialization observed approximately **3.59 GB free** on C: (3,860,254,720 bytes) using `Get-Volume`. Check again immediately before acquiring any artifact.

## Mobile reference

| Component | Reference |
|---|---|
| Device | OPPO A77s, model CPH2473 |
| SoC | Qualcomm Snapdragon 680 |
| CPU | ARM64 octa-core |
| GPU | Adreno 610 |
| Physical RAM | 8 GB |
| Storage | 128 GB |
| OS | Android |

These mobile specifications are project-provided and have not yet been independently inspected with ADB.

## Environment observed on initialization

- Git 2.53.0.windows.3.
- Flutter 3.41.7 stable; Dart 3.11.5.
- ADB 1.0.41, platform-tools 37.0.0-14910828.
- Python launcher `py` reports Python 3.14.4; `pip` reports 26.0.1.
- `python` resolves to the Microsoft Store execution alias and does not launch an interpreter successfully.
- CMake was not found on PATH.
- No model or llama.cpp binaries were found in the initially empty repository.

Available disk space is a constraint. Do not fetch the estimated ~484 MB model, runtime archives, or duplicate SDKs until exact sizes and headroom have been checked. The initial scripts report current space and never download files.
