#include <ps4_vk_wsi.h>

/* Callback passed through OrbisZinkConfig to the Mesa hook. This deliberately
 * uses OpenCE's WSI from the same Mesa/RADV integration rather than combining
 * it with ps4-kit's separate RADV archives.
 */
extern "C" void *orbis_zink_opence_vk_proc_provider(void) {
    return opence::ps4::vk_get_instance_proc_addr();
}
