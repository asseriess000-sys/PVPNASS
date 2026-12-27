package bridge

import (
	"errors"
	"os"
	"path/filepath"

	"github.com/xtls/xray-core/common/geodata"
)

var errGeoDirectory = errors.New("geodata")

// Под mu. Если вернуть прежние таблицы удалось не полностью, даже тот же
// путь требует явной повторной загрузки до допуска следующего сеанса.
var geoReloadPending bool

func selectGeoDirectory(path string) error {
	mu.Lock()
	defer mu.Unlock()
	if running != nil || cleanupFailed || !filepath.IsAbs(path) || filepath.Clean(path) != path {
		return errGeoDirectory
	}
	const key = "XRAY_LOCATION_ASSET"
	old := os.Getenv(key)
	if old == path && !geoReloadPending {
		return nil
	}
	for _, name := range []string{"geoip.dat", "geosite.dat"} {
		info, err := os.Lstat(filepath.Join(path, name))
		if err != nil || !info.Mode().IsRegular() || info.Size() == 0 {
			return errGeoDirectory
		}
	}
	if os.Setenv(key, path) != nil {
		return errGeoDirectory
	}
	// У реестров Xray ключи состоят из имён файлов и тегов. Одной смены
	// XRAY_LOCATION_ASSET недостаточно, пока сборщик мусора не удалил
	// слабые ссылки на объекты, созданные при предыдущем подключении.
	if old == "" && !geoReloadPending || refreshGeoTables() == nil {
		geoReloadPending = false
		return nil
	}
	// IP и домены загружаются отдельно. Даже при частичной ошибке нужно
	// вернуть оба набора, чтобы следующий сеанс не смешал два выпуска.
	geoReloadPending = os.Setenv(key, old) != nil || refreshGeoTables() != nil
	return errGeoDirectory
}

func refreshGeoTables() (err error) {
	defer func() {
		if recover() != nil {
			err = errGeoDirectory
		}
	}()
	return errors.Join(geodata.IPReg.Reload(), geodata.DomainReg.Reload())
}
